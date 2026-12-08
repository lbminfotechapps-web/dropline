class ProjectSubmission {
  const ProjectSubmission({
    required this.userId,
    required this.projectType,
    required this.projectName,
    this.companyId = '',
    this.newCompanyName = '',
  });

  final String userId;
  final String projectType;
  final String projectName;
  final String companyId;
  final String newCompanyName;
}

class SubmittedProject {
  const SubmittedProject({
    required this.projectId,
    required this.projectName,
    required this.projectType,
    required this.companyId,
    required this.companyName,
  });

  final String projectId;
  final String projectName;
  final String projectType;
  final String companyId;
  final String companyName;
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
