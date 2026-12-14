import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:dropline/core/session/session_monitor.dart';

import 'package:dio/dio.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/session/session_verification_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('checks every active minute and immediately on resume', (
    tester,
  ) async {
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var count = 0;
    final monitor = SessionMonitor(() => count++);
    await tester.pump(const Duration(seconds: 59));
    expect(count, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(count, 1);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(minutes: 2));
    expect(count, 1);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(count, 2);
    await tester.pump(const Duration(minutes: 1));
    expect(count, 3);
    monitor.dispose();
    await tester.pump(const Duration(minutes: 1));
    expect(count, 3);
  });
  const secure = FlutterSecureStorage();
  final storage = SecureStorage(secure);
  late SessionVerificationService service;
  late Object response;
  final requests = <RequestOptions>[];
  String login(String id) => jsonEncode({
    'result': [
      {'fld_user_id': id},
    ],
  });
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      SecureStorage.loginResponseKey: login('8'),
      SecureStorage.punchInResponseKey: '[]',
    });
    requests.clear();
    response = {'flag': 1};
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) async {
            requests.add(request);
            if (response == 'offline') {
              handler.reject(DioException(requestOptions: request));
              return;
            }
            if (response == 'changed') {
              await secure.write(
                key: SecureStorage.loginResponseKey,
                value: login('9'),
              );
              response = {'flag': 1};
            }
            handler.resolve(Response(requestOptions: request, data: response));
          },
        ),
      );
    service = SessionVerificationService(dio, storage);
  });

  test(
    'deactivation clears both records and concurrent calls share a POST',
    () async {
      expect(await Future.wait([service.verify(), service.verify()]), [
        true,
        true,
      ]);
      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/user_login_verify');
      expect(Map.fromEntries((request.data as FormData).fields), {
        'login_user_id': '8',
      });
      expect(await storage.getUserId(), isEmpty);
      expect(await secure.read(key: SecureStorage.punchInResponseKey), isNull);
      expect(await service.verify(), isFalse);
      expect(requests, hasLength(1));
    },
  );

  test(
    'active, offline and malformed responses preserve session until retry',
    () async {
      for (final value in [
        {'flag': 0},
        'offline',
        'invalid json',
        {'status': true},
      ]) {
        response = value;
        expect(await service.verify(), isFalse);
        expect(await storage.getUserId(), '8');
        expect(await secure.read(key: SecureStorage.punchInResponseKey), '[]');
      }
      response = '{"flag":"1"}';
      expect(await service.verify(), isTrue);
    },
  );

  test('stale response cannot log out a different user', () async {
    response = 'changed';
    expect(await service.verify(), isFalse);
    expect(await storage.getUserId(), '9');
  });
}
