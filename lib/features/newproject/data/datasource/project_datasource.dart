import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';

import '../../domain/entity/project_submission.dart';
import '../model/project_submission_model.dart';

class ProjectDatasource {
  ProjectDatasource(this._dio);

  final Dio _dio;

  Future<ProjectSubmissionResponse> addProject(
    ProjectSubmission request,
  ) async {
    final response = await _dio.post<dynamic>(
      ApiClient.submitProject,
      data: FormData.fromMap({
        'login_user_id': request.userId,
        'project_type': request.projectType,
        'project_name': request.projectName,
        'company_id': request.companyId,
        'new_company_name': request.newCompanyName,
        if (request.tradeId.isNotEmpty) 'trade_id': request.tradeId,
        if (request.otherTradeName.isNotEmpty)
          'trade_other': request.otherTradeName,
      }),
    );

    final data = response.data;
    final json = data is String ? jsonDecode(data) : data;
    if (json is! Map) {
      throw const FormatException('Invalid project submission response');
    }
    return parseProjectSubmission(json);
  }
}
