import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/di/profile_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:dropline/features/profile/presentation/pages/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('loads the signed-in profile and leaves private rows unchecked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      SecureStorage.loginResponseKey: jsonEncode({
        'result': [
          {'fld_user_id': '4', 'fld_mobile_no': '+441234567890'},
        ],
      }),
    });
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            if (request.path != '/get_user_profile') {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: {'status': true, 'result': []},
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'status': true,
                  'result': [
                    {'fld_user_id': '9', 'fld_name': 'Other account'},
                    {
                      'fld_user_id': '4',
                      'fld_name': 'Suraj',
                      'fld_job_trade': 'Site Manager',
                      'fld_user_type': 'Employer',
                      'fld_health_support': 'Request a private conversation',
                      'fld_country_name': 'Australia',
                      'fld_company_name': 'Example Builder',
                      'fld_company_id': 'DL-C-6M2N8Q',
                      'fld_kin_name': 'Taylor',
                      'certificate': [
                        {
                          'fld_certificate_id': '1',
                          'fld_certificate_name': 'Site safety training',
                          'fld_certificate_file': 'certificate.pdf',
                          'fld_expiry_flag': '1',
                          'fld_expiry_date': '30/12/2026',
                        },
                      ],
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
    addTearDown(sl.reset);
    sl.registerSingleton<Dio>(dio);
    sl.registerSingleton(SecureStorage(const FlutterSecureStorage()));
    initProfileDi(sl);

    await tester.pumpWidget(const MaterialApp(home: DroplineCard()));
    await tester.pumpAndSettle();

    final request = requests.single;
    expect(request.path, '/get_user_profile');
    expect(request.method, 'POST');
    expect((request.data as FormData).fields.single.value, '4');
    expect((request.data as FormData).fields.single.key, 'login_user_id');
    expect(find.text('My card'), findsOneWidget);
    expect(find.text('Suraj'), findsOneWidget);
    expect(find.text('Employer'), findsOneWidget);
    expect(find.textContaining('User type:'), findsNothing);
    expect(find.text('Other account'), findsNothing);
    expect(find.text('Expires 30 Dec 2026'), findsOneWidget);
    expect(find.text('+441234567890'), findsOneWidget);

    CheckboxListTile tile(String text) => tester.widget<CheckboxListTile>(
      find.ancestor(
        of: find.text(text),
        matching: find.byType(CheckboxListTile),
      ),
    );
    bool checked(String text) => tile(text).value!;

    for (final missing in ['Email address']) {
      expect(checked(missing), isFalse);
      expect(tile(missing).onChanged, isNull);
    }
    expect(find.textContaining('Country of work'), findsNothing);
    expect(find.textContaining('Company'), findsNothing);
    expect(find.text('Example Builder'), findsNothing);
    expect(checked('Suraj'), isTrue);
    expect(checked('Site safety training'), isFalse);
    expect(checked('Next of kin'), isFalse);
    expect(checked('Medical / support info'), isFalse);
    expect(find.text('Request a private conversation'), findsOneWidget);
    await tester.ensureVisible(find.text('Site safety training'));
    await tester.tap(find.text('Site safety training'));
    await tester.pumpAndSettle();
    expect(checked('Site safety training'), isTrue);
    expect(checked('Next of kin'), isFalse);

    await tester.tap(find.text('Site safety training'));
    await tester.ensureVisible(find.text('+441234567890'));
    await tester.tap(find.text('+441234567890'));
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    MethodCall? shared;
    messenger.setMockMethodCallHandler(channel, (call) async {
      shared = call;
      return 'success';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.tap(find.text('Share selected'));
    await tester.pumpAndSettle();
    expect(shared?.method, 'share');
    expect((shared?.arguments as Map)['text'], 'Suraj\nSite Manager');

    await tester.ensureVisible(find.text('Medical / support info'));
    await tester.tap(find.text('Medical / support info'));
    await tester.tap(find.text('Share selected'));
    await tester.pumpAndSettle();
    expect(
      (shared?.arguments as Map)['text'],
      contains('Medical / support info — Request a private conversation'),
    );

    await tester.pumpWidget(const MaterialApp(home: MyProfilePage()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Health & support'));
    await tester.tap(find.text('Health & support'));
    await tester.pumpAndSettle();

    final options = tester.widget<RadioGroup<String>>(
      find.byType(RadioGroup<String>),
    );
    expect(options.groupValue, 'Request a private conversation');
  });
}
