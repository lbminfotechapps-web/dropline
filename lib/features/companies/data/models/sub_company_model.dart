import '../../domain/entities/sub_company_entity.dart';

class SubCompanyResponseModel extends SubCompanyResponseEntity {
  const SubCompanyResponseModel({
    required super.status,
    required super.message,
    required super.projectMainCompanyName,
    required super.projectTradeName,
    required super.result,
  });

  factory SubCompanyResponseModel.fromJson(Map<String, dynamic> json) {
    final resultJson = json['result'];

    return SubCompanyResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      projectMainCompanyName:
          json['project_main_company_name']?.toString() ?? '',
      projectTradeName:
          json['project_trade_name']?.toString() ?? '',
      result: resultJson is List
          ? resultJson.map((item) {
              return SubCompanyModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <SubCompanyModel>[],
    );
  }
}

class SubCompanyModel extends SubCompanyEntity {
  const SubCompanyModel({
    required super.id,
    required super.projectId,
    required super.projectName,
    required super.projectType,
    required super.companyId,
    required super.companyName,
    required super.subCompanyName,
    required super.tradeId,
    required super.tradeName,
    required super.subCompanyNo,
    super.contractorType,
    super.projectMainCompanyName,
    super.projectTradeName,
  });

  factory SubCompanyModel.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key]?.toString() ?? '';

    return SubCompanyModel(
      id: read('fld_sub_company_id'),
      projectId: read('fld_project_id'),
      projectName: read('fld_project_name'),
      projectType: read('fld_project_type'),
      companyId: read('fld_company_id'),
      companyName: read('fld_company_name'),
      subCompanyName: read('fld_sub_company_name'),
      tradeId: read('fld_trade_id'),
      tradeName: read('fld_trade_name'),
      subCompanyNo: read('fld_subcompany_no'),
      contractorType: read('fld_contractor_type'),
      projectMainCompanyName: read('fld_project_main_company_name'),
      projectTradeName: read('fld_project_trade_name'),
    );
  }
}