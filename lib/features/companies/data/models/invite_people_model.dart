import '../../domain/entities/invite_people_entity.dart';

class InvitePeopleResponseModel extends InvitePeopleResponseEntity {
  const InvitePeopleResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory InvitePeopleResponseModel.fromJson(Map<String, dynamic> json) {
    final resultJson = json['result'];

    return InvitePeopleResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: resultJson is List
          ? resultJson.map((item) {
              return InvitePeopleModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <InvitePeopleModel>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'result': result.map(_invitePeopleToJson).toList(),
    };
  }
}

class InvitePeopleModel extends InvitePeopleEntity {
  const InvitePeopleModel({
    required super.userId,
    required super.createdBy,
      required super.invitedDate,
    required super.name,
    required super.mobileNo,
    required super.subCompanyDetails,
    required super.roleTaskDetails,
    required super.permissionCount,
  });

  factory InvitePeopleModel.fromJson(Map<String, dynamic> json) {
    final subCompanyJson = json['sub_company_details'];
    final roleTaskJson = json['role_task_details'];

    return InvitePeopleModel(
      userId: json['fld_user_id']?.toString() ?? '',
      createdBy: json['fld_created_by']?.toString() ?? '',
       invitedDate: json['invite_date']?.toString() ?? '',
      name: json['fld_name']?.toString() ?? '',
      mobileNo: json['fld_mobile_no']?.toString() ?? '',
      subCompanyDetails: subCompanyJson is List
          ? subCompanyJson.map((item) {
              return SubCompanyDetailModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <SubCompanyDetailModel>[],
      roleTaskDetails: roleTaskJson is List
          ? roleTaskJson.map((item) {
              return RoleTaskDetailModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <RoleTaskDetailModel>[],
      permissionCount:
          int.tryParse(json['permission_cnt']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => _invitePeopleToJson(this);
}

class SubCompanyDetailModel extends SubCompanyDetailEntity {
  const SubCompanyDetailModel({
    required super.subCompanyAdminDetId,
    required super.projectId,
    required super.id,
    required super.roleId,
    required super.roleName,
    required super.projectName,
    required super.subCompanyName,
    required super.status,
  });

  factory SubCompanyDetailModel.fromJson(Map<String, dynamic> json) {
    return SubCompanyDetailModel(
      subCompanyAdminDetId:
          json['fld_subcom_admin_det_id']?.toString() ?? '',
      projectId: json['fld_project_id']?.toString() ?? '',
      id: json['fld_id']?.toString() ?? '',
      roleId: json['fld_role_id']?.toString() ?? '',
      roleName: json['fld_role_name']?.toString() ?? '',
      projectName: json['fld_project_name']?.toString() ?? '',
      subCompanyName: json['fld_sub_company_name']?.toString() ?? '',
      status: json['fld_status']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => _subCompanyDetailToJson(this);
}

class RoleTaskDetailModel extends RoleTaskDetailEntity {
  const RoleTaskDetailModel({
    required super.adminTaskDetId,
    required super.roleTaskDefineId,
    required super.taskFlag,
    required super.roleTaskName,
  });

  factory RoleTaskDetailModel.fromJson(Map<String, dynamic> json) {
    return RoleTaskDetailModel(
      adminTaskDetId: json['fld_admin_task_det_id']?.toString() ?? '',
      roleTaskDefineId:
          json['fld_role_task_define_id']?.toString() ?? '',
      taskFlag: json['fld_task_flag']?.toString() ?? '',
      roleTaskName: json['fld_role_task_name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => _roleTaskDetailToJson(this);
}

// These helpers accept entities because the lists inherited by the models
// are typed as entity lists.
Map<String, dynamic> _invitePeopleToJson(InvitePeopleEntity person) {
  return {
    'fld_user_id': person.userId,
    'fld_created_by': person.createdBy,
    'fld_name': person.name,
    'fld_mobile_no': person.mobileNo,
    'sub_company_details': person.subCompanyDetails
        .map(_subCompanyDetailToJson)
        .toList(),
    'role_task_details': person.roleTaskDetails
        .map(_roleTaskDetailToJson)
        .toList(),
    'permission_cnt': person.permissionCount,
  };
}

Map<String, dynamic> _subCompanyDetailToJson(SubCompanyDetailEntity detail) {
  return {
    'fld_subcom_admin_det_id': detail.subCompanyAdminDetId,
    'fld_project_id': detail.projectId,
    'fld_id': detail.id,
    'fld_role_id': detail.roleId,
    'fld_role_name': detail.roleName,
    'fld_project_name': detail.projectName,
    'fld_sub_company_name': detail.subCompanyName,
    'fld_status': detail.status,
  };
}

Map<String, dynamic> _roleTaskDetailToJson(RoleTaskDetailEntity task) {
  return {
    'fld_admin_task_det_id': task.adminTaskDetId,
    'fld_role_task_define_id': task.roleTaskDefineId,
    'fld_task_flag': task.taskFlag,
    'fld_role_task_name': task.roleTaskName,
  };
}