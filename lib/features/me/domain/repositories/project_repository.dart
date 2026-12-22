import 'package:dropline/features/me/data/models/role_task_model.dart';

import '../entities/project_entity.dart';

abstract class ProjectRepository {
  Future<List<ProjectEntity>> getProjects(String userId);

 Future<RoleTaskResponseModel> getUserProjectAccess(String userId,String projectId);
  
}
