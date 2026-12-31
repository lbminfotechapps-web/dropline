import 'dart:async';

import 'package:dropline/app.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/services/notification_service.dart';
import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/features/event/data/repositories/in_memory_location_repository.dart';
import 'package:dropline/features/event/domain/repositories/location_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';



Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Uses the native Firebase configuration for each platform:
  // Android: google-services.json
  // iOS: GoogleService-Info.plist
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  await initGlobalDi();

  runApp(
    RepositoryProvider<LocationRepository>(
      create: (_) => InMemoryLocationRepository(),
      child: const MyApp(),
    ),
  );

  // Initialize after runApp so a permission prompt or a token retry
  // does not delay displaying the app.
  unawaited(_initializeNotifications());
}

Future<void> _initializeNotifications() async {
  var countryStarted = false;
  void startCountryDetection() {
    if (countryStarted) return;
    countryStarted = true;
    unawaited(CountryService.initialize());
  }
  try {
    await NotificationService.instance.initialize(
      onPermissionHandled: startCountryDetection,
    );
  } catch (e, stackTrace) {
    debugPrint('Notification initialization error: $e');
    debugPrintStack(stackTrace: stackTrace);
    startCountryDetection();
  }
}
