import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/myMoney/data/model/shift_details_model.dart';
import 'package:flutter/foundation.dart';

class Mymoneydatasource {
  final DioClient dioClient;

  Mymoneydatasource(this.dioClient);

  Future<void> storeShiftData(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      if (kDebugMode) {
        debugPrint('POST ${ApiClient.submitProjectShift}');
        for (final field in requestData.fields) {
          debugPrint('${field.key}: ${field.value}');
        }
      }
      final response = await dioClient.client.post(
        ApiClient.submitProjectShift,
        data: requestData,
      );

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Shift response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to save Shift',
        );
      }
    } on DioException catch (e) {
      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to save Shift');
    }
  }

  Future<ShiftDetailsResponseModel> getShiftDetails(
    String userId,
    String projectId,
    String type,
    String fromDate,
    String toDate,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.getProjectShift,
      data: FormData.fromMap({
        'login_user_id': userId,
        'project_id': projectId,
        'type': type,
        'from_date': fromDate,
        'to_date': toDate,
      }),
    );

    debugPrint('Shift GET URL: ${response.requestOptions.uri}');
    debugPrint('Shift STATUS CODE: ${response.statusCode}');
    debugPrint('Shift RESPONSE: ${response.data}');
    debugPrint('User ID: $userId');
    debugPrint('Project ID: $projectId');
    debugPrint('type: $type');
    debugPrint('from_date: $fromDate');
    debugPrint('to_date: $toDate');

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw const FormatException('Invalid shift details response');
    }

    final json = Map<String, dynamic>.from(data);

    if (json['status'] == false) {
      final message = json['message']?.toString().trim() ?? '';

      throw Exception(
        message.isEmpty ? 'Failed to load shift details' : message,
      );
    }

    return ShiftDetailsResponseModel.fromJson(json);
  }
}
