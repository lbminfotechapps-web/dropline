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
  });
}
