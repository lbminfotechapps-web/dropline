import 'package:dropline/features/me/data/models/role_task_model.dart';

import '../../domain/entities/project_entity.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/project_remote_data_source.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  final ProjectRemoteDataSource remoteDataSource;

  ProjectRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ProjectEntity>> getProjects(String userId) async {
    return await remoteDataSource.getProjects(userId);
  }

  @override
  Future<RoleTaskResponseModel> getUserProjectAccess(
    String userId,
    String projectId,
  ) async {
    return await remoteDataSource.getUserProjectAccess(userId, projectId);
  }
}
