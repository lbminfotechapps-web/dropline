import '../entity/project_submission.dart';

abstract class ProjectRepo {
  Future<ProjectSubmissionResponse> addProject(ProjectSubmission request);
}
