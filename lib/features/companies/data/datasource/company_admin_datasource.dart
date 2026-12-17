import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/widgets.dart';
import '../../domain/entities/company_admin_entity.dart';
import '../models/company_admin_model.dart';

class CompanyAdminDatasource {
  final Dio dio;
  CompanyAdminDatasource(this.dio);
  Future<List<CompanyAdminModel>> getPendingInvitations({
    required String loginUserId,
    required String projectId,
  }) async {
    final response = await dio.post(
      ApiClient.getAdminPendingInvitation,
      data: FormData.fromMap({
        'login_user_id': loginUserId,
        'project_id': projectId,
      }),
    );
    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (data is! Map)
      throw const FormatException('Invalid pending invitations response');
    if (data['status'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Unable to load pending invitations',
      );
    }
    final dynamic result = data['result'];
    if (result is! List)
      throw const FormatException('Invalid pending invitations list');
    return result.map((item) {
      if (item is! Map)
        throw const FormatException('Invalid pending invitation');
      return CompanyAdminModel.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<CompanyAdminModel> updateInvitation({
    required String loginUserId,
    required String adminOwnerId,
  }) async {
    final response = await dio.post(
      ApiClient.update_admin_invitation,
      data: FormData.fromMap({
        'login_user_id': loginUserId,
        'admin_owner_id': adminOwnerId,
      }),
    );
    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (data is! Map)
      throw const FormatException('Invalid invitation response');
    if (data['status'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Unable to update invitation',
      );
    }
    final dynamic result = data['result'];
    if (result is! List || result.isEmpty || result.first is! Map) {
      throw const FormatException('Updated admin details not found');
    }
    return CompanyAdminModel.fromJson(
      Map<String, dynamic>.from(result.first as Map),
    );
  }

  Future<CompanyAdminModel> submit(CompanyAdminRequest request) async {
    try {
      final response = await dio.post(
        ApiClient.submit_company_admin_owner,
        data: FormData.fromMap({
          'login_user_id': request.loginUserId,
          'company_id': request.companyId,
          'project_id': request.projectId,
          'sub_company_id': request.subCompanyId,
          'admin_owner_name': request.name,
          'mobile_no': request.mobile,
          'role_id': request.roleId,
          'task_define_arr': jsonEncode(
            request.tasks.entries
                .map(
                  (task) => {
                    'task_define_id': task.key,
                    'flag': task.value ? 1 : 0,
                  },
                )
                .toList(),
          ),
        }),
      );
      final dynamic data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (data is! Map) throw const FormatException('Invalid admin response');
      if (data['status'] != true)
        throw Exception(
          data['message']?.toString() ?? 'Unable to create admin',
        );
      final dynamic result = data['result'];
      if (result is! List || result.isEmpty || result.first is! Map)
        throw const FormatException('Admin details not found');
      return CompanyAdminModel.fromJson(
        Map<String, dynamic>.from(result.first as Map),
      );
    } on DioException catch (error) {
      final dynamic data = error.response?.data;
      throw Exception(
        data is Map
            ? data['message']?.toString() ?? 'Unable to create admin'
            : error.message ?? 'Network error',
      );
    }
  }

  Future<void> invitePerson(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      assert(() {
        for (final field in requestData.fields) {
          debugPrint('Invite Person form ${field.key}: ${field.value}');
        }
        for (final file in requestData.files) {
          debugPrint(
            'Invite form ${file.key}: filename=${file.value.filename}, '
            'size=${file.value.length}, contentType=${file.value.contentType}',
          );
        }
        return true;
      }());
      final response = await dio.post(
        ApiClient.submitInvitePerson,
        data: requestData,
      );

      print('Invite Person API URL: ${response.requestOptions.uri}');
      print('Invite Person response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Invite Person response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to invite person',
        );
      }
    } on DioException catch (e) {
      debugPrint('Invite Person API error: ${e.message}');
      debugPrint('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      if (responseData != null) {
        // 1. Strip HTML tags to isolate the actual SQL/PHP error text
        final rawText = responseData.toString();
        final cleanText = rawText
            .replaceAll(
              RegExp(r'<style[^>]*>[\s\S]*?</style>'),
              '',
            ) // Remove CSS
            .replaceAll(RegExp(r'<[^>]*>'), ' ') // Remove HTML tags
            .replaceAll(RegExp(r'\s+'), ' ') // Collapse extra spaces/newlines
            .trim();

        // 2. Print in 800-character chunks so Logcat never cuts it off
        const chunkSize = 800;
        for (var i = 0; i < cleanText.length; i += chunkSize) {
          final end = (i + chunkSize < cleanText.length)
              ? i + chunkSize
              : cleanText.length;
          debugPrint(
            'FULL ERROR [${i ~/ chunkSize}]: ${cleanText.substring(i, end)}',
          );
        }
      }

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to Invite Person');
    }
  }
}
