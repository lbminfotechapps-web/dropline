class RoleTaskResponseEntity {
  final bool status;
  final String message;
  final List<RoleTaskEntity> result;

  const RoleTaskResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class RoleTaskEntity {
  final String adminTaskDetId;
  final String roleTaskDefineId;
  final String taskFlag;
  final String roleTaskName;
  final String taskType;

  const RoleTaskEntity({
    required this.adminTaskDetId,
    required this.roleTaskDefineId,
    required this.taskFlag,
    required this.roleTaskName,
    required this.taskType,
  });

  bool get isEnabled => taskFlag == '1';
}
