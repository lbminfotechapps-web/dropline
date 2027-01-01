import 'package:dropline/features/me/domain/entities/role_task_entity.dart';

class ProjectAccessConstants {
  ProjectAccessConstants._();

  static const String manageEventCategories = 'C';

  static const String manageAreas = 'A';

  static const String addCompanies = 'P';

  static const String manageOwnTeam = 'IM';

  static const String viewCompanyRecords = 'V';

  static bool canAddCompany(RoleTaskResponseEntity? access) {
    if (access == null) return true;
    if (!access.status) return false;
    return access.result.any((task) =>
        task.taskType.trim().toUpperCase() == addCompanies && task.isEnabled);
  }

  static const Set<String> companiesAndPeople = {
    addCompanies,
    manageOwnTeam,
  };
}
