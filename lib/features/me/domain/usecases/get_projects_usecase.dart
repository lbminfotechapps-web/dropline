import 'package:dropline/features/me/data/models/role_task_model.dart';

import '../entities/project_entity.dart';
import '../repositories/project_repository.dart';

class GetProjectsUseCase {
  final ProjectRepository repository;

  const GetProjectsUseCase(this.repository);

  Future<List<ProjectEntity>> call(String userId) {
    return repository.getProjects(userId);
  }

  Future<RoleTaskResponseModel> getUserProjectAccess(
    String userId,
    String projectId,
  ) async {
    return await repository.getUserProjectAccess(userId, projectId);
  }
}
