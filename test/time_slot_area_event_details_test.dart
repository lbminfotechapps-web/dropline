import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/event/data/repositories/remote_time_slot_records_repository.dart';
import 'package:dropline/features/event/domain/usecases/load_time_slot_records.dart';
import 'package:dropline/features/event/presentation/pages/my_updates_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('time slot area and event details appear in all four previews', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      SecureStorage.loginResponseKey: jsonEncode({
        'result': [
          {'fld_user_id': '4'},
        ],
      }),
    });

    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.path, '/get_project_time_slot_files');
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'status': true,
                  'result': {
                    'date': '2026-12-10',
                    'events': [
                      {
                        'event_id': '6',
                        'project_id': '2',
                        'category_id': '8',
                        'event_category_event_id': '9',
                        'fld_time': '15:45:00',
                        'area_event_det': 'Level 3 · Safety check',
                        'files': [
                          {'file_id': '1', 'type': 'IMAGE', 'created_date': '2026-12-10 09:42:00', 'created_by': 'Suraj', 'sub_company_name': 'Test'},
                          {
                            'file_id': '2',
                            'type': 'PDF',
                            'file_name': 'Inspection PDF',
                            'area_event_det': {'area': 'Loading bay'},
                          },
                          {'file_id': '3', 'type': 'AUDIO'},
                        ],
                        'notes': [
                          {'note_id': '1', 'note': 'Inspection complete', 'created_date': '2026-12-10 14:35:00'},
                        ],
                      },
                    ],
                  },
                },
              ),
            );
          },
        ),
      );
    addTearDown(sl.reset);
    sl.registerSingleton(SecureStorage(const FlutterSecureStorage()));
    sl.registerSingleton(
      LoadTimeSlotRecords(RemoteTimeSlotRecordsRepository(dio)),
    );

    await tester.pumpWidget(const MaterialApp(home: MyUpdatesPage()));
    await tester.pumpAndSettle();
    expect(find.text('15:45'), findsNWidgets(4));

    for (final (card, preview, details) in [
      (
        find.byIcon(Icons.image_not_supported_outlined),
        'Photo',
        'Level 3 · Safety check',
      ),
      (find.text('Inspection PDF'), 'PDF', 'Loading bay'),
      (find.text('Inspection complete'), 'Note', 'Level 3 · Safety check'),
      (
        find.byIcon(Icons.graphic_eq_rounded),
        'Voice note',
        'Level 3 · Safety check',
      ),
    ]) {
      final tile = find.ancestor(of: card, matching: find.byType(InkWell));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.text('10 Dec 2026'), findsOneWidget);
      if (preview == 'Photo') expect(find.text('Suraj (Test)'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(preview)),
        findsOneWidget,
      );
      expect(find.text('Area'), findsOneWidget);
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Event'), findsOneWidget);
      expect(find.text('Category ID'), findsNothing);
      expect(find.text('Event type ID'), findsNothing);
      expect(find.text(details), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
