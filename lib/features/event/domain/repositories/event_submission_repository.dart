import '../entities/event_submission.dart';

abstract interface class EventSubmissionRepository {
  Future<void> save(EventSubmission submission);
}
