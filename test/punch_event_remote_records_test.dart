import 'package:dropline/features/event/data/repositories/event_draft_store.dart';
import 'package:dropline/features/punch/presentation/widgets/punch_event_records.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows and opens a server note under today', (tester) async {
    final now = DateTime.now();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: PunchEventRecords(records: [
        EventDraftRecord(
          date: now,
          projectId: '18',
          item: const EventDraftItem(
            id: '18:20:note:1',
            type: EventItemType.note,
            name: 'Note',
            text: 'Work completed',
          ),
        ),
      ])),
    ));
    expect(find.text('1 items'), findsOneWidget);
    expect(find.text('Work completed'), findsOneWidget);
    await tester.tap(find.text('Work completed'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);
  });

  testWidgets('saves an edited server note using its original ID', (tester) async {
    String? savedId;
    String? savedNote;
    var refreshed = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: PunchEventRecords(
        records: [EventDraftRecord(
          date: DateTime.now(),
          projectId: '18',
          remoteRecordId: '21',
          item: const EventDraftItem(id: '18:20:note:21', type: EventItemType.note, name: 'Note', text: 'Before'),
        )],
        onUpdate: (record, {note, filePath}) async {
          savedId = record.remoteRecordId;
          savedNote = note;
        },
        onChanged: () async { refreshed = true; },
      )),
    ));
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'After');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedId, '21');
    expect(savedNote, 'After');
    expect(refreshed, isTrue);
  });
}
