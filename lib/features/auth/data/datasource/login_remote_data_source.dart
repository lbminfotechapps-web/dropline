import 'dart:convert';

import 'package:dropline/core/services/notification_service.dart';
import 'package:flutter/foundation.dart';

import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dio/dio.dart';
import 'package:dropline/features/auth/data/model/login_response_model.dart';

abstract class LoginRemoteDataSource {
  Future<LoginResponseModel> login({
    required String name,
    required String mobileNumber,
    required String mobileInfo,
    required String fcmToken,
    required String otp,
    required String macAddress,
  });

  Future<LoginResponseModel> loginVerify({
    required String mobileNumber,

    required String otp,
  });
}

class LoginRemoteDataSourceImpl implements LoginRemoteDataSource {
  final Dio dio;

  LoginRemoteDataSourceImpl(this.dio);

  @override
  Future<LoginResponseModel> login({
    required String name,
    required String mobileNumber,
    required String mobileInfo,
    required String fcmToken,
    required String macAddress,
    required String otp,
  }) async {
    try {
      // ================================
      // GET FIREBASE FCM TOKEN
      // ================================

      final String actualFcmToken = fcmToken.trim().isNotEmpty
          ? fcmToken
          : await NotificationService.instance.getTokenForLogin();

      // ================================
      // PREPARE REQUEST
      // ================================

      final requestData = {
        'name': name,
        'mobile_number': mobileNumber,
        'mobile_info': mobileInfo,
        'fcm_token': actualFcmToken,
        'macAddress': macAddress,
        'otp': otp,
      };

      if (kDebugMode) {
        debugPrint('========== LOGIN REQUEST ==========');
        debugPrint('Name: $name');
        debugPrint('Mobile Number: $mobileNumber');
        debugPrint('Mobile Info: $mobileInfo');
        debugPrint('Mac Address: $macAddress');
        debugPrint('FCM Token: $actualFcmToken');
        debugPrint('===================================');
      }

      final response = await dio.post(
        ApiClient.login,
        data: requestData,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      if (kDebugMode) {
        debugPrint('OTP request response status: ${response.statusCode}');
      }

      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      if (data is! Map) {
        throw Exception('Invalid server response');
      }

      return LoginResponseModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Connection timed out. Please try again.');
      }

      if (e.type == DioExceptionType.connectionError) {
        throw Exception('Cannot connect to server.');
      }

      throw Exception(
        'Login request failed: ${e.response?.statusCode ?? e.message}',
      );
    }
  }

  @override
  Future<LoginResponseModel> loginVerify({
    required String mobileNumber,
    required String otp,
  }) async {
    try {
      final requestData = {'mobile_number': mobileNumber, 'otp': otp};
      if (kDebugMode) {
        debugPrint(
          'LOGIN VERIFY REQUEST: ${jsonEncode({...requestData, 'otp': '[redacted]'})}',
        );
      }
      final response = await dio.post(
        ApiClient.verifyOtp,
        data: requestData,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      if (kDebugMode) {
        debugPrint('LOGIN VERIFY RESPONSE STATUS: ${response.statusCode}');
      }

      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      if (data is! Map) {
        throw Exception('Invalid server response');
      }

      return LoginResponseModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Connection timed out. Please try again.');
      }

      if (e.type == DioExceptionType.connectionError) {
        throw Exception('Cannot connect to server.');
      }

      throw Exception(
        'Login request failed: ${e.response?.statusCode ?? e.message}',
      );
    }
  }
}
