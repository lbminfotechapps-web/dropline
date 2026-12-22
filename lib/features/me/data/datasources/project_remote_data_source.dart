import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/me/data/models/role_task_model.dart';
import 'package:flutter/material.dart';

import '../models/project_model.dart';

abstract class ProjectRemoteDataSource {
  Future<List<ProjectModel>> getProjects(String userId);

  Future<RoleTaskResponseModel> getUserProjectAccess(
    String userId,
    String projectId,
  );
}

class ProjectRemoteDataSourceImpl implements ProjectRemoteDataSource {
  final DioClient dioClient;

  ProjectRemoteDataSourceImpl(this.dioClient);

  @override
  Future<List<ProjectModel>> getProjects(String userId) async {
    final response = await dioClient.client.post(
      ApiClient.getProject,
      data: FormData.fromMap({"login_user_id": userId}),
    );

    print('user id $userId');

    final dynamic decoded = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (decoded is! Map) {
      throw const FormatException(
        'Invalid project response: expected an object',
      );
    }
    final data = Map<String, dynamic>.from(decoded);

    if (data['status'] == true) {
      final dynamic result = data['result'] ?? [];
      if (result is! List) {
        throw const FormatException('Invalid project result: expected a list');
      }

      return result.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Invalid project entry: expected an object',
          );
        }
        return ProjectModel.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    }

    throw Exception(data['message']?.toString() ?? 'Failed to fetch projects');
  }

  @override
  Future<RoleTaskResponseModel> getUserProjectAccess(
    String userId,
    String projectId,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.getUserProjectAccess,
      data: FormData.fromMap({
        'login_user_id': userId,
        'project_id': projectId,
      }),
    );

    debugPrint('role access GET URL: ${response.requestOptions.uri}');
    debugPrint('role access  STATUS CODE: ${response.statusCode}');
    debugPrint('role access  RESPONSE: ${response.data}');
    debugPrint('User ID: $userId');
    debugPrint('Project ID: $projectId');

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw const FormatException('Invalid role access response');
    }

    final json = Map<String, dynamic>.from(data);

    if (json['status'] == false) {
      final message = json['message']?.toString().trim() ?? '';

      throw Exception(
        message.isEmpty ? 'Failed to load role access  details' : message,
      );
    }

    return RoleTaskResponseModel.fromJson(json);
  }
}
