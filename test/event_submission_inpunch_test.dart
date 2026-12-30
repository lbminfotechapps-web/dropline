import 'package:dio/dio.dart';
import 'package:dropline/features/event/data/repositories/remote_event_submission_repository.dart';
import 'package:dropline/features/event/domain/entities/event_draft_scope.dart';
import 'package:dropline/features/event/domain/entities/event_submission.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sends inpunch ID with and without event details', () async {
    var requests = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        final fields = Map<String, String>.fromEntries((request.data as FormData).fields);
        expect(fields['inpunch_id'], '123');
        requests++;
        handler.resolve(Response(requestOptions: request, data: {'status': true}));
      }));
    final repository = RemoteEventSubmissionRepository(dio);
    final scope = EventDraftScope(
      userId: '14', projectId: '18', date: DateTime(2026), timeSlotId: '40',
    );
    for (final withEvent in [true, false]) {
      await repository.save(EventSubmission(
        scope: scope,
        inpunchId: '123',
        areaIds: withEvent ? ['22'] : null,
        categoryId: withEvent ? '110' : null,
        eventId: withEvent ? '443' : null,
        notes: const ['Note'],
        attachments: const [],
      ));
    }
    expect(requests, 2);
  });
}
