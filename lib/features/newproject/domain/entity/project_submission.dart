class ProjectSubmission {
  const ProjectSubmission({
    required this.userId,
    required this.projectType,
    required this.projectName,
    this.companyId = '',
    this.newCompanyName = '',
    this.tradeId = '',
    this.otherTradeName = '',
  });

  final String userId;
  final String projectType;
  final String projectName;
  final String companyId;
  final String newCompanyName;
  final String tradeId;
  final String otherTradeName;
}

class SubmittedProject {
  const SubmittedProject({
    required this.projectId,
    required this.projectName,
    required this.projectType,
    required this.companyId,
    required this.companyName,
    this.projectMobile = '',
  });

  final String projectId;
  final String projectName;
  final String projectType;
  final String companyId;
  final String companyName;
  final String projectMobile;
}

class ProjectSubmissionResponse {
  const ProjectSubmissionResponse({
    required this.status,
    required this.message,
    required this.result,
  });

  final bool status;
  final String message;
  final List<SubmittedProject> result;
}
