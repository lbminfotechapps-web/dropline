import '../../domain/entities/role_task_entity.dart';

class RoleTaskResponseModel extends RoleTaskResponseEntity {
  const RoleTaskResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory RoleTaskResponseModel.fromJson(Map<String, dynamic> json) {
    return RoleTaskResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: (json['result'] as List<dynamic>? ?? [])
          .map((item) => RoleTaskModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'result': result
          .map(
            (item) => {
              'fld_admin_task_det_id': item.adminTaskDetId,
              'fld_role_task_define_id': item.roleTaskDefineId,
              'fld_task_flag': item.taskFlag,
              'fld_role_task_name': item.roleTaskName,
              'fld_task_type': item.taskType,
            },
          )
          .toList(),
    };
  }
}

class RoleTaskModel extends RoleTaskEntity {
  const RoleTaskModel({
    required super.adminTaskDetId,
    required super.roleTaskDefineId,
    required super.taskFlag,
    required super.roleTaskName,
    required super.taskType,
  });

  factory RoleTaskModel.fromJson(Map<String, dynamic> json) {
    return RoleTaskModel(
      adminTaskDetId: json['fld_admin_task_det_id']?.toString() ?? '',
      roleTaskDefineId: json['fld_role_task_define_id']?.toString() ?? '',
      taskFlag: json['fld_task_flag']?.toString() ?? '0',
      roleTaskName: json['fld_role_task_name']?.toString() ?? '',
      taskType: json['fld_task_type']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_admin_task_det_id': adminTaskDetId,
      'fld_role_task_define_id': roleTaskDefineId,
      'fld_task_flag': taskFlag,
      'fld_role_task_name': roleTaskName,
      'fld_task_type': taskType,
    };
  }
}
