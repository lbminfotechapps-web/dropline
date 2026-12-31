import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/certificate/data/certificate_invite_model.dart';
import 'package:dropline/features/certificate/data/certificate_model.dart';
import 'package:dropline/features/certificate/data/shared_profile_model.dart';
import 'package:flutter/widgets.dart';

class Certificatedatasource {
  final DioClient dioClient;

  Certificatedatasource(this.dioClient);

  Future<void> storeCertificateData(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      assert(() {
        for (final field in requestData.fields) {
          debugPrint('Certificate form ${field.key}: ${field.value}');
        }
        for (final file in requestData.files) {
          debugPrint(
            'Certificate form ${file.key}: filename=${file.value.filename}, '
            'size=${file.value.length}, contentType=${file.value.contentType}',
          );
        }
        return true;
      }());
      final response = await dioClient.client.post(
        ApiClient.submitCertificate,
        data: requestData,
      );

      print('Certificate add API URL: ${response.requestOptions.uri}');
      print('Certificate response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid certificate response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to save certificate',
        );
      }
    } on DioException catch (e) {
      print('certificate API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to save certificate',
      );
    }
  }

  Future<List<CertificateModel>> getCertificateList(
    String userId,
    String type,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.getCertificate,
      data: FormData.fromMap({'login_user_id': userId, 'type': type}),
    );

    debugPrint('Certificate STATUS CODE: ${response.statusCode}');
    debugPrint('Certificate RESPONSE: ${response.data}');
    debugPrint('UserId: $userId');
    debugPrint('type: $type');
    print('Certificate get API URL: ${response.requestOptions.uri}');
    final data = response.data is String
        ? jsonDecode(response.data)
        : response.data;

    if (data is Map && data['status'] == false) {
      if (data['message']?.toString().trim().toLowerCase() ==
          'records not found') {
        return [];
      }
      throw Exception(
        data['message']?.toString() ?? 'Failed to load certificates',
      );
    }
    final result = data is Map ? data['result'] : data;
    if (result is! List) {
      throw const FormatException('Invalid certificate list response');
    }
    return result
        .map(
          (item) =>
              CertificateModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<SharedProfileResponseModel> getSentReceivedCardList(
    String userId,
    String type,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.getSendReceivedCards,
      data: FormData.fromMap({'login_user_id': userId, 'type': type}),
    );

    debugPrint('Shared Profile STATUS CODE: ${response.statusCode}');
    debugPrint('Shared Profile API URL: ${response.requestOptions.uri}');

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw const FormatException('Invalid shared profile response');
    }

    final responseJson = Map<String, dynamic>.from(data);
    final message = responseJson['message']?.toString() ?? '';

    if (responseJson['status'] == false) {
      if (message.trim().toLowerCase() == 'records not found') {
        // Preserve the API's status and message, with an empty result.
        return SharedProfileResponseModel(
          status: false,
          message: message,
          result: const [],
        );
      }

      throw Exception(
        message.isNotEmpty ? message : 'Failed to load shared profiles',
      );
    }

    if (responseJson['status'] != true) {
      throw const FormatException('Invalid shared profile status');
    }

    if (responseJson['result'] is! List) {
      throw const FormatException('Invalid shared profile list');
    }

    return SharedProfileResponseModel.fromJson(responseJson);
  }

  Future<void> shareCertificateInvite(Map<String, dynamic> formData) async {
    try {
      final requestData = FormData.fromMap(formData);
      assert(() {
        for (final field in requestData.fields) {
          debugPrint('Certificate share ${field.key}: ${field.value}');
        }
        for (final file in requestData.files) {
          debugPrint(
            'Certificate share ${file.key}: filename=${file.value.filename}, '
            'size=${file.value.length}, contentType=${file.value.contentType}',
          );
        }
        return true;
      }());
      final response = await dioClient.client.post(
        ApiClient.submitCertificateInvite,
        data: requestData,
      );

      print('Certificate add API URL: ${response.requestOptions.uri}');
      print('Certificate response: ${response.data}');

      final dynamic data = response.data;
      final dynamic decoded = data is String ? jsonDecode(data) : data;

      if (decoded is! Map) {
        throw const FormatException('Invalid certificate response format');
      }

      final jsonData = Map<String, dynamic>.from(decoded);

      if (jsonData['status'] != true) {
        throw Exception(
          jsonData['message']?.toString() ?? 'Failed to save certificate',
        );
      }
    } on DioException catch (e) {
      print('certificate API error: ${e.message}');
      print('Response: ${e.response?.data}');
      print('HTTP status: ${e.response?.statusCode}');

      final responseData = e.response?.data;

      final errorMessage = responseData is Map
          ? responseData['message']?.toString()
          : null;

      throw Exception(
        errorMessage ?? e.message ?? 'Failed to save certificate',
      );
    }
  }

  Future<CertificateInviteResponseModel> getSentReceivedCertificateList(
    String userId,
    String sendToUserId,
    String type,
  ) async {
    final response = await dioClient.client.post(
      ApiClient.certificateSendReceived,
      data: FormData.fromMap({
        'login_user_id': userId,
        'send_to_user_id': sendToUserId,
        'type': type,
      }),
    );

    debugPrint(
      'Shared get certificatesend received  STATUS CODE: ${response.statusCode}',
    );
    debugPrint(
      'Shared get certificatesend received  API URL: ${response.requestOptions.uri}',
    );

    debugPrint('User id: $userId');
    debugPrint('send to id: $sendToUserId');
    debugPrint('type: $type');

    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map) {
      throw const FormatException(
        'Invalid get certificatesend received response',
      );
    }

    final responseJson = Map<String, dynamic>.from(data);
    final message = responseJson['message']?.toString() ?? '';

    if (responseJson['status'] == false) {
      if (message.trim().toLowerCase() == 'records not found') {
        // Preserve the API's status and message, with an empty result.
        return CertificateInviteResponseModel(
          status: false,
          message: message,
          result: const [],
        );
      }

      throw Exception(
        message.isNotEmpty
            ? message
            : 'Failed to load get certificatesend received ',
      );
    }

    if (responseJson['status'] != true) {
      throw const FormatException(
        'Invalid get certificatesend received  status',
      );
    }

    if (responseJson['result'] is! List) {
      throw const FormatException('Invalid get certificatesend received  list');
    }

    return CertificateInviteResponseModel.fromJson(responseJson);
  }
}
