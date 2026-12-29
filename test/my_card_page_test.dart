import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/di/profile_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:dropline/features/profile/presentation/pages/profile.dart';
import 'package:flutter/material.dart';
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
            if (request.path == '/verify_mobile_no') {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: {
                    'status': true,
                    'result': [
                      {
                        'fld_user_id': '3',
                        'fld_name': 'Test Recipient',
                        'fld_mobile_no': '1234567890',
                        'fld_isdeleted': '0',
                      },
                    ],
                  },
                ),
              );
              return;
            }
            if (request.path == '/submit_share_profile') {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: {
                    'status': true,
                    'message': 'Profile shared successfully.',
                    'result': [],
                  },
                ),
              );
              return;
            }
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
                      'fld_address_line_1': '42 Example Street',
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
    expect(find.text('My Cards'), findsOneWidget);
    expect(find.text('Suraj'), findsOneWidget);
    expect(find.text('Employer'), findsNothing);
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
    expect(tile('Address').onChanged, isNotNull);
    expect(find.text('Request a private conversation'), findsOneWidget);
    await tester.ensureVisible(find.text('Site safety training'));
    await tester.tap(find.text('Site safety training'));
    await tester.pumpAndSettle();
    expect(checked('Site safety training'), isTrue);
    expect(checked('Next of kin'), isFalse);

    await tester.tap(find.text('Site safety training'));
    await tester.ensureVisible(find.text('+441234567890'));
    await tester.tap(find.text('+441234567890'));
    Future<Map<String, String>> openAndVerify() async {
      final before = requests.length;
      await tester.tap(find.text('Share selected'));
      await tester.pumpAndSettle();
      expect(find.text('Verify mobile number'), findsOneWidget);
      final input = find.byType(TextField).last;
      Future<void> verify(String number) async {
        await tester.enterText(input, number);
        await tester.tap(find.text('Verify'));
        await tester.pumpAndSettle();
      }

      await verify('1111111111');
      expect(find.textContaining('No matching account'), findsOneWidget);
      await verify('1234567890');
      expect(find.text('Test Recipient'), findsOneWidget);
      expect(requests.last.method, 'POST');
      expect(Map.fromEntries((requests.last.data as FormData).fields), {
        'mobile_no': '1234567890',
      });
      await tester.enterText(input, '1234567891');
      await tester.pumpAndSettle();
      expect(find.text('Test Recipient'), findsNothing);
      await verify('1234567890');
      expect(
        requests.skip(before).every((r) => r.path == '/verify_mobile_no'),
        isTrue,
      );
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      final post = requests.last;
      expect(post.path, '/submit_share_profile');
      expect(post.method, 'POST');
      expect(find.text('Profile shared successfully.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      return Map.fromEntries((post.data as FormData).fields);
    }

    expect(await openAndVerify(), {
      'login_user_id': '4',
      'share_to_mobile_no': '1234567890',
      'share_to_user_id': '3',
      'is_name_share': '1',
      'is_job_trade_share': '1',
      'is_mobile_no_share': '',
      'is_email_share': '',
      'is_address_share': '',
      'is_next_kin_share': '',
      'is_medical_info_share': '',
      'certificate_arr': '[]',
    });
    await tester.ensureVisible(find.text('Site safety training'));
    await tester.tap(find.text('Site safety training'));
    await tester.ensureVisible(find.text('Medical / support info'));
    await tester.tap(find.text('Medical / support info'));
    await tester.ensureVisible(find.text('Address'));
    await tester.tap(find.text('Address'));
    final selected = await openAndVerify();
    expect(selected['is_address_share'], '1');
    expect(selected['is_medical_info_share'], '1');
    expect(selected['is_next_kin_share'], '');
    expect(jsonDecode(selected['certificate_arr']!), [
      {'certificate_id': '1', 'flag': 1},
    ]);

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
