import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';

// Add your DioClient and ApiClient imports here.

class Areadatasource {
  final DioClient dioClient;

  Areadatasource(this.dioClient);

  Future<void> storeAreaData(Map<String, dynamic> formData) async {
    try {
      final areaDetails = formData['area_det_arr'];

      if (areaDetails == null) {
        throw const FormatException('area_det_arr is required');
      }

      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'project_id': formData['project_id'],
        'main_area': formData['main_area'],
        'sub_area': formData['sub_area'],
        'smaller_area': formData['smaller_area'],
        'smallest_area': formData['smallest_area'],
        'area_det_arr': areaDetails is String
            ? areaDetails
            : jsonEncode(areaDetails),
      });

      final response = await dioClient.client.post(
        ApiClient.submitProjectArea,
        data: requestData,
      );

      print('Project API URL: ${response.requestOptions.uri}');
      print('Project response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid project response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to save project area',
        );
      }
    } on DioException catch (e) {
      print('Project API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to save project area',
      );
    }
  }
}
