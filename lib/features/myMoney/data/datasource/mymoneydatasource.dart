import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:flutter/cupertino.dart';

class Mymoneydatasource {
  final DioClient dioClient;

  Mymoneydatasource(this.dioClient);

  Future<void> storeShiftData(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      assert(() {
        for (final field in requestData.fields) {
          debugPrint('Shift form ${field.key}: ${field.value}');
        }
        for (final file in requestData.files) {
          debugPrint(
            'Shift form ${file.key}: filename=${file.value.filename}, '
            'size=${file.value.length}, contentType=${file.value.contentType}',
          );
        }
        return true;
      }());
      final response = await dioClient.client.post(
        ApiClient.submitProjectShift,
        data: requestData,
      );

      print('Shift add API URL: ${response.requestOptions.uri}');
      print('Shift response: ${response.data}');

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
      print('Shift API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to save Shift');
    }
  }

  // Future<List<CertificateModel>> getCertificateList(
  //   String userId,
  //   String type,
  // ) async {
  //   final response = await dioClient.client.post(
  //     ApiClient.getCertificate,
  //     data: FormData.fromMap({'login_user_id': userId, 'type': type}),
  //   );

  //   debugPrint('Certificate STATUS CODE: ${response.statusCode}');
  //   debugPrint('Certificate RESPONSE: ${response.data}');
  //   debugPrint('UserId: $userId');
  //   debugPrint('type: $type');
  //   print('Certificate get API URL: ${response.requestOptions.uri}');
  //   final data = response.data is String
  //       ? jsonDecode(response.data)
  //       : response.data;

  //   if (data is Map && data['status'] == false) {
  //     throw Exception(
  //       data['message']?.toString() ?? 'Failed to load certificates',
  //     );
  //   }
  //   final result = data is Map ? data['result'] : data;
  //   if (result is! List) {
  //     throw const FormatException('Invalid certificate list response');
  //   }
  //   return result
  //       .map(
  //         (item) =>
  //             CertificateModel.fromJson(Map<String, dynamic>.from(item as Map)),
  //       )
  //       .toList();
  // }
}
