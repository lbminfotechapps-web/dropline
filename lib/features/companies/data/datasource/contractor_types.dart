import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

Future<List<String>> loadContractorTypes({
  required Dio dio,
  required String userId,
  required String loginMobile,
  required String projectMobile,
  required String projectId,
  required String companyId,
}) async {
  if (loginMobile.trim().isNotEmpty &&
      loginMobile.trim() == projectMobile.trim()) {
    return const ['Sub Contractor', 'Sub Sub Contractor'];
  }

  final params = {
    'login_user_id': userId.trim(),
    'project_id': projectId.trim(),
    'company_id': companyId.trim(),
  };
  if (kDebugMode) {
    debugPrint('get_contractors_type POST PARAMETERS: $params');
  }
  final response = await dio.post(
    ApiClient.getContractorsType,
    data: FormData.fromMap(params),
  );
  final dynamic data = response.data is String
      ? jsonDecode(response.data as String)
      : response.data;
  if (data is! Map) {
    throw const FormatException('Expected an API response object');
  }
  final status = data['status']?.toString().trim().toLowerCase();
  final result = data['result'];
  if (kDebugMode) {
    debugPrint(
      'get_contractors_type status=$status result=${result is List ? result.length : result.runtimeType}',
    );
  }
  if (status != 'true' && status != '1') {
    final message = data['message']?.toString().trim() ?? '';
    throw StateError(
      message.isEmpty ? 'Contractor type request failed' : message,
    );
  }
  if (result is! List || result.any((item) => item is! String)) {
    throw const FormatException('Expected a list of contractor types');
  }
  return result
      .cast<String>()
      .map((type) => type.trim())
      .where(
        (type) => type.isNotEmpty && type.toLowerCase() != 'main contractor',
      )
      .toSet()
      .toList();
}
