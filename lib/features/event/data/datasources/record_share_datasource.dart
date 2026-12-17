import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/event/data/model/shared_files_model.dart';
import 'package:flutter/foundation.dart';

class RecordShareDatasource {
  final DioClient dioClient;

  RecordShareDatasource(this.dioClient);

  Future<void> shareRecordData(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      assert(() {
        for (final field in requestData.fields) {
          debugPrint('Record share ${field.key}: ${field.value}');
        }
        for (final file in requestData.files) {
          debugPrint(
            'Record share ${file.key}: filename=${file.value.filename}, '
            'size=${file.value.length}, contentType=${file.value.contentType}',
          );
        }
        return true;
      }());
      final response = await dioClient.client.post(
        ApiClient.shareRecordData,
        data: requestData,
      );

      print('Record share API URL: ${response.requestOptions.uri}');
      print('Record share response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Record share response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to save Record share',
        );
      }
    } on DioException catch (e) {
      print('Record share API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to Record share');
    }
  }

  Future<SharedFilesResponseModel> getSentReceivedRecordList(
    String userId,
    String sentUserId,
    String type,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.getSentReceivedRecord,
      data: FormData.fromMap({
        'login_user_id': userId,
        'send_to_user_id': sentUserId,
        'type': type,
      }),
    );
    debugPrint('userId: ${userId}');
    debugPrint('sendreceived userid: ${sentUserId}');
    debugPrint('type: ${type}');
    debugPrint('Shared Profile STATUS CODE: ${response.statusCode}');
    debugPrint('Shared Profile API URL: ${response.requestOptions.uri}');

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw const FormatException('Invalid Gt Sent received response');
    }

    final responseJson = Map<String, dynamic>.from(data);
    final message = responseJson['message']?.toString() ?? '';

    if (responseJson['status'] == false) {
      if (message.trim().toLowerCase() == 'records not found') {
        // Preserve the API's status and message, with an empty result.
        return SharedFilesResponseModel(
          status: false,
          message: message,
          result: const [],
        );
      }

      throw Exception(
        message.isNotEmpty
            ? message
            : 'Failed to load get sent received records',
      );
    }

    if (responseJson['status'] != true) {
      throw const FormatException('Invalid get sent received records status');
    }

    if (responseJson['result'] is! List) {
      throw const FormatException('Invalid get sent received records list');
    }

    return SharedFilesResponseModel.fromJson(responseJson);
  }
}
