import '../../domain/entity/project_submission.dart';

ProjectSubmissionResponse parseProjectSubmission(Map<dynamic, dynamic> json) {
  return ProjectSubmissionResponse(
    status: json['status'] == true,
    message: json['message']?.toString() ?? '',
    result: (json['result'] as List<dynamic>? ?? const []).map((item) {
      final project = item as Map;
      return SubmittedProject(
        projectId: project['fld_project_id']?.toString() ?? '',
        projectName: project['fld_project_name']?.toString() ?? '',
        projectType: project['fld_project_type']?.toString() ?? '',
        companyId: project['fld_company_id']?.toString() ?? '',
        companyName: project['fld_company_name']?.toString() ?? '',
      );
    }).toList(),
  );
}
