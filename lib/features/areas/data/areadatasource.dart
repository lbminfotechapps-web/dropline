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

  Future<void> updateMainArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'building_id': formData['building_id'],
        'building_name': formData['building_name'],
      });

      final response = await dioClient.client.post(
        ApiClient.updateMainArea,
        data: requestData,
      );

      print('Update Main Area API URL: ${response.requestOptions.uri}');
      print('Update Main Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Update Main Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Update Main Area ',
        );
      }
    } on DioException catch (e) {
      print('Update Main Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Update Main Area',
      );
    }
  }

  Future<void> updateSubArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'level_id': formData['level_id'],
        'level_name': formData['level_name'],
      });

      final response = await dioClient.client.post(
        ApiClient.updateSubArea,
        data: requestData,
      );

      print('Update Sub Area API URL: ${response.requestOptions.uri}');
      print('Update Sub Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Update Sub Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Update Sub Area ',
        );
      }
    } on DioException catch (e) {
      print('Update Sub Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to Update Sub Area');
    }
  }

  Future<void> updateSmallerArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'apprtment_id': formData['apprtment_id'],
        'apprtment_name': formData['apprtment_name'],
      });

      final response = await dioClient.client.post(
        ApiClient.updateSmallerArea,
        data: requestData,
      );

      print('Update Smaller Area API URL: ${response.requestOptions.uri}');
      print('Update Smaller Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Update Smaller Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Update Smaller Area ',
        );
      }
    } on DioException catch (e) {
      print('Update Smaller Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Update Smaller Area',
      );
    }
  }

  Future<void> updateSmallesttArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'room_id': formData['room_id'],
        'room_name': formData['room_name'],
      });

      final response = await dioClient.client.post(
        ApiClient.updateSmallestArea,
        data: requestData,
      );

      print('Update Smallest Area API URL: ${response.requestOptions.uri}');
      print('Update Smallest Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Update Smallest Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Update Smallest Area ',
        );
      }
    } on DioException catch (e) {
      print('Update Smallest Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Update Smallest Area',
      );
    }
  }

  Future<void> deleteMainArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'building_id': formData['building_id'],
      });

      final response = await dioClient.client.post(
        ApiClient.deleteMainArea,
        data: requestData,
      );

      print('Delete Main Area API URL: ${response.requestOptions.uri}');
      print('Delete Main Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Delete Main Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Delete Main Area ',
        );
      }
    } on DioException catch (e) {
      print('Delete Main Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Delete Main Area',
      );
    }
  }

  Future<void> deleteSubArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'level_id': formData['level_id'],
      });

      final response = await dioClient.client.post(
        ApiClient.deleteSubArea,
        data: requestData,
      );

      print('Delete Sub Area API URL: ${response.requestOptions.uri}');
      print('Delete Sub Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Delete Sub Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Delete Sub Area ',
        );
      }
    } on DioException catch (e) {
      print('Delete Sub Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(errorMessage ?? e.message ?? 'Failed to Delete Sub Area');
    }
  }

  Future<void> deleteSmallerArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'apprtment_id': formData['apprtment_id'],
      });

      final response = await dioClient.client.post(
        ApiClient.deleteSmallerArea,
        data: requestData,
      );

      print('Delete Smaller Area API URL: ${response.requestOptions.uri}');
      print('Delete Smaller Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Delete Smaller Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Delete Smaller Area ',
        );
      }
    } on DioException catch (e) {
      print('Delete Smaller Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Delete Smaller Area',
      );
    }
  }

  Future<void> deleteSmallesttArea(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap({
        'login_user_id': formData['login_user_id'],
        'room_id': formData['room_id'],
      });

      final response = await dioClient.client.post(
        ApiClient.deleteSmallestArea,
        data: requestData,
      );

      print('Delete Smallest Area API URL: ${response.requestOptions.uri}');
      print('Delete Smallest Area response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid Delete Smallest Area format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to Delete Smallest Area ',
        );
      }
    } on DioException catch (e) {
      print('Delete Smallest Area API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to Delete Smallest Area',
      );
    }
  }
}
