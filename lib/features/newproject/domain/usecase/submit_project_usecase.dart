import '../entity/project_submission.dart';
import '../repository/project_repo.dart';

class SubmitProjectUsecase {
  SubmitProjectUsecase(this._repository);

  final ProjectRepo _repository;

  Future<ProjectSubmissionResponse> call(ProjectSubmission request) {
    return _repository.addProject(request);
  }
}
