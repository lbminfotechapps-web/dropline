class SubCompanyResponseEntity {
  final bool status;
  final String message;

  // Top-level response fields
  final String projectMainCompanyName;
  final String projectTradeName;

  final List<SubCompanyEntity> result;

  const SubCompanyResponseEntity({
    required this.status,
    required this.message,
    required this.projectMainCompanyName,
    required this.projectTradeName,
    required this.result,
  });
}

class SubCompanyEntity {
  final String id;
  final String projectId;
  final String projectName;
  final String projectType;
  final String companyId;
  final String companyName;
  final String subCompanyName;
  final String tradeId;
  final String tradeName;
  final String subCompanyNo;
  final String contractorType;

  // Fields inside each result item
  final String projectMainCompanyName;
  final String projectTradeName;

  const SubCompanyEntity({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.projectType,
    required this.companyId,
    required this.companyName,
    required this.subCompanyName,
    required this.tradeId,
    required this.tradeName,
    required this.subCompanyNo,
    this.contractorType = '',
    this.projectMainCompanyName = '',
    this.projectTradeName = '',
  });
}