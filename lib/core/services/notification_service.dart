import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  
  await Firebase.initializeApp();

  if (kDebugMode) {
    debugPrint('========== FCM BACKGROUND ==========');
    debugPrint('Message ID: ${message.messageId}');
    debugPrint('Title: ${message.notification?.title}');
    debugPrint('Body: ${message.notification?.body}');
    debugPrint('Data: ${message.data}');
    debugPrint('====================================');
  }

  // For a background message with a notification payload,
  // the operating system normally displays the notification.
  // Do not show another local notification here.
}

class NotificationService {
  NotificationService._();
String? _cachedFcmToken;

String? get cachedFcmToken => _cachedFcmToken;
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'dropline_general_notifications';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    _channelId,
    'Dropline Notifications',
    description: 'General notifications for Dropline',
    importance: Importance.high,
  );

  bool _initialized = false;

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  /// Call once after Firebase.initializeApp().
  Future<void> initialize({void Function()? onPermissionHandled}) async {
    if (_initialized) return;

    await _initializeLocalNotifications();
    await _requestNotificationPermission();
    onPermissionHandled?.call();

    // On iOS, Firebase displays notification alerts in the foreground.
    // On Android, we display them using flutter_local_notifications.
    if (Platform.isIOS) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    _listenForForegroundMessages();
    _listenForNotificationTaps();
    _listenForTokenRefresh();

    _initialized = true;

    // Handle an FCM notification that launched a terminated app.
    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      _handleNotificationTap(
        initialMessage.data,
        source: 'App opened from terminated state',
      );
    }

    await getFcmTokenWithRetry();
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      // Permission is requested separately through Firebase Messaging.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;

        if (kDebugMode) {
          debugPrint('Local notification tapped. Payload: $payload');
        }

        if (payload == null || payload.isEmpty) {
          _handleNotificationTap(
            <String, dynamic>{},
            source: 'Android foreground notification',
          );
          return;
        }

        try {
          final decoded = jsonDecode(payload);

          if (decoded is Map) {
            _handleNotificationTap(
              Map<String, dynamic>.from(decoded),
              source: 'Android foreground notification',
            );
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Notification payload decode error: $e');
          }
        }
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_channel);

    // Check whether a local notification launched the app.
    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp == true) {
      if (kDebugMode) {
        debugPrint(
          'App opened from local notification: '
          '${launchDetails?.notificationResponse?.payload}',
        );
      }
    }
  }

  Future<void> _requestNotificationPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (kDebugMode) {
      debugPrint('Notification permission: ${settings.authorizationStatus}');
    }
  }

void _listenForForegroundMessages() {
  _foregroundSubscription?.cancel();

  _foregroundSubscription = FirebaseMessaging.onMessage.listen(
    (RemoteMessage message) {
      if (kDebugMode) {
        debugPrint('========== FCM FOREGROUND ==========');
        debugPrint('Message ID: ${message.messageId}');
        debugPrint('Notification title: ${message.notification?.title}');
        debugPrint('Notification body: ${message.notification?.body}');
        debugPrint('Data: ${message.data}');
        debugPrint('====================================');
      }

      if (Platform.isAndroid) {
        unawaited(_showAndroidNotification(message));
      }
    },
    onError: (Object error) {
      if (kDebugMode) {
        debugPrint('Foreground message error: $error');
      }
    },
  );
}

Future<void> _showAndroidNotification(
  RemoteMessage message,
) async {
  // Support both standard notification payloads and the
  // data fields currently sent by your backend.
  final title = message.notification?.title ??
      message.data['notificationTitle']?.toString();

  final body = message.notification?.body ??
      message.data['notificationMessage']?.toString();

  if ((title == null || title.isEmpty) &&
      (body == null || body.isEmpty)) {
    if (kDebugMode) {
      debugPrint('No notification title or message to display.');
    }
    return;
  }

  try {
    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Dropline Notifications',
          channelDescription: 'General notifications for Dropline',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(message.data),
    );
  } catch (e, stackTrace) {
    if (kDebugMode) {
      debugPrint('Error displaying notification: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}

  void _listenForNotificationTaps() {
    _openedAppSubscription?.cancel();

    _openedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      RemoteMessage message,
    ) {
      _handleNotificationTap(
        message.data,
        source: 'App opened from background',
      );
    });
  }

  void _handleNotificationTap(
    Map<String, dynamic> data, {
    required String source,
  }) {
    if (kDebugMode) {
      debugPrint('========== NOTIFICATION TAP ==========');
      debugPrint('Source: $source');
      debugPrint('Data: $data');
      debugPrint('======================================');
    }

    // TODO: Connect navigation to AppRouter after you decide
    // which screen should open for each notification type.
  }

void _listenForTokenRefresh() {
  _tokenSubscription?.cancel();

  _tokenSubscription = _messaging.onTokenRefresh.listen(
    (String token) {

      // Update cached FCM token
      _cachedFcmToken = token;

      if (kDebugMode) {
        debugPrint('========== FCM TOKEN REFRESHED ==========');
        debugPrint(token);
        debugPrint('=========================================');
      }

      // TODO: Update token on backend for logged-in user.
    },
    onError: (Object error) {
      if (kDebugMode) {
        debugPrint('FCM token refresh error: $error');
      }
    },
  );
}
  /// Fetch the current FCM token.
  ///
  /// Returns null if it is not available yet or an error occurs.
Future<String?> getFcmToken() async {
  try {
    if (Platform.isIOS) {
      final apnsToken = await _messaging.getAPNSToken();

      if (apnsToken == null) {
        if (kDebugMode) {
          debugPrint('APNs token is not available yet.');
        }

        return null;
      }
    }

    final token = await _messaging.getToken();

    // Store generated FCM token
    _cachedFcmToken = token;

    if (kDebugMode) {
      debugPrint('========== FCM TOKEN ==========');
      debugPrint(token ?? 'FCM token not available');
      debugPrint('===============================');
    }

    return token;
  } catch (e, stackTrace) {
    if (kDebugMode) {
      debugPrint('FCM token error: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    return null;
  }
}


Future<String> getTokenForLogin() async {
  final cachedToken = _cachedFcmToken;

  if (cachedToken != null && cachedToken.isNotEmpty) {
    return cachedToken;
  }

  final token = await getFcmTokenWithRetry();

  return token ?? '';
}
  /// iOS may need a little time to obtain its APNs token.
  Future<String?> getFcmTokenWithRetry({
    int attempts = 5,
    Duration delay = const Duration(seconds: 3),
  }) async {
    for (int attempt = 1; attempt <= attempts; attempt++) {
      final token = await getFcmToken();

      if (token != null && token.isNotEmpty) {
        return token;
      }

      if (attempt < attempts) {
        if (kDebugMode) {
          debugPrint('Retrying FCM token: $attempt/$attempts');
        }

        await Future<void>.delayed(delay);
      }
    }

    return null;
  }
}
