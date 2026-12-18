class InvitePeopleResponseEntity {
  final bool status;
  final String message;
  final List<InvitePeopleEntity> result;

  const InvitePeopleResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class InvitePeopleEntity {
  final String userId;
  final String createdBy;
  final String invitedDate;
  final String name;
  final String mobileNo;
  final List<SubCompanyDetailEntity> subCompanyDetails;
  final List<RoleTaskDetailEntity> roleTaskDetails;
  final int permissionCount;

  const InvitePeopleEntity({
    required this.userId,
    required this.createdBy,
     required this.invitedDate,
    required this.name,
    required this.mobileNo,
    required this.subCompanyDetails,
    required this.roleTaskDetails,
    required this.permissionCount,
  });
}

class SubCompanyDetailEntity {
  final String subCompanyAdminDetId;
  final String projectId;
  final String id;
  final String roleId;
  final String roleName;
  final String projectName;
  final String subCompanyName;
  final String status;

  const SubCompanyDetailEntity({
    required this.subCompanyAdminDetId,
    required this.projectId,
    required this.id,
    required this.roleId,
    required this.roleName,
    required this.projectName,
    required this.subCompanyName,
    required this.status,
  });
}

class RoleTaskDetailEntity {
  final String adminTaskDetId;
  final String roleTaskDefineId;
  final String taskFlag;
  final String roleTaskName;

  const RoleTaskDetailEntity({
    required this.adminTaskDetId,
    required this.roleTaskDefineId,
    required this.taskFlag,
    required this.roleTaskName,
  });
}