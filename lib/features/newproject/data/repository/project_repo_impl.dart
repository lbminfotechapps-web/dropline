import '../../domain/entity/project_submission.dart';
import '../../domain/repository/project_repo.dart';
import '../datasource/project_datasource.dart';

class ProjectRepoImpl implements ProjectRepo {
  ProjectRepoImpl(this._datasource);

  final ProjectDatasource _datasource;

  @override
  Future<ProjectSubmissionResponse> addProject(ProjectSubmission request) {
    return _datasource.addProject(request);
  }
}
