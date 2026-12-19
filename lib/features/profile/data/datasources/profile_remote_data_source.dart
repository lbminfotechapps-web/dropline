import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/material.dart';

class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getCountries(String countryName) async {
    final body = await _post(ApiClient.getCountry, {
      'country_name': countryName,
    });
    return _options(body);
  }

  Future<List<dynamic>> getJobTrades() async {
    return _options(await _post(ApiClient.getJobTrade, const {}));
  }

  Future<Map<String, dynamic>> getUserProfile(String userId) async {
    final body = await _post(ApiClient.getUserProfile, {
      'login_user_id': userId,
    });
    final result = body['result'];
    if (result is! List) {
      throw const FormatException('Invalid user profile response.');
    }
    for (final row in result) {
      if (row is Map && row['fld_user_id']?.toString().trim() == userId) {
        return Map<String, dynamic>.from(row);
      }
    }
    throw StateError('No profile was found for this account.');
  }

  Future<String> updateProfile(Map<String, String> fields) async {
    final body = await _post(ApiClient.updateUserProfile, fields);
    final result = body['result'];
    if (result is! Map ||
        result['login_user_id']?.toString() != fields['login_user_id']) {
      throw const FormatException('Invalid profile update confirmation.');
    }
    final message = body['message']?.toString().trim() ?? '';
    return message.isEmpty ? 'Profile updated successfully.' : message;
  }

  List<dynamic> _options(Map body) {
    final result = body['result'];
    if (result is! List) {
      throw const FormatException('Invalid profile options response.');
    }
    return result;
  }

Future<Map> _post(
  String path,
  Map<String, String> fields,
) async {
  // Print request details
  debugPrint('========== POST REQUEST ==========');
  debugPrint('URL: ${_dio.options.baseUrl}$path');

  fields.forEach((key, value) {
    debugPrint('$key: $value');
  });

  debugPrint('==================================');

  final response = await _dio.post<dynamic>(
    path,
    data: FormData.fromMap(fields),
  );

  // Print response
  debugPrint('========== POST RESPONSE ==========');
  debugPrint('Status code: ${response.statusCode}');
  debugPrint('Response: ${response.data}');
  debugPrint('===================================');

  final data = response.data;
  final body = data is String ? jsonDecode(data) : data;

  if (body is! Map) {
    throw const FormatException('Invalid profile response.');
  }

  if (body['status'] != true && body['status']?.toString() != '1') {
    final message = body['message']?.toString().trim() ?? '';

    throw StateError(
      message.isEmpty ? 'Profile request failed.' : message,
    );
  }

  return body;
}
}
