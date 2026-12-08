import '../../domain/entities/company_entity.dart';

class CompanyModel extends CompanyEntity {
  const CompanyModel({
    required super.companyId,
    required super.companyName,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      companyId: json['fld_company_id']?.toString() ?? '',
      companyName: json['fld_company_name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_company_id': companyId,
      'fld_company_name': companyName,
    };
  }
}