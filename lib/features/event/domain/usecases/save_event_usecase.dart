import '../entities/event_submission.dart';
import '../repositories/event_submission_repository.dart';

class SaveEventUsecase {
  const SaveEventUsecase(this._repository);

  final EventSubmissionRepository _repository;

  Future<void> call(EventSubmission submission) => _repository.save(submission);
}
