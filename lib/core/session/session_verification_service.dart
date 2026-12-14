import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../api_constant/api_client.dart';
import '../secure_storage/secure_storage.dart';

class SessionVerificationService {
  SessionVerificationService(this._dio, this._storage);

  final Dio _dio;
  final SecureStorage _storage;
  Future<bool>? _pending;

  /// Returns true only when the current session was deactivated.
  Future<bool> verify() =>
      _pending ??= _check().whenComplete(() => _pending = null);

  Future<bool> _check() async {
    try {
      final id = (await _storage.getUserId()).trim();
      if (id.isEmpty) return false;
      final response = await _dio
          .post(
            ApiClient.userLoginVerify,
            data: FormData.fromMap({'login_user_id': id}),
            options: Options(receiveTimeout: const Duration(seconds: 5)),
          )
          .timeout(const Duration(seconds: 6));
      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (data is! Map || data['flag']?.toString().trim() != '1') {
        return false;
      }
      // A different user may have signed in while the request was pending.
      if ((await _storage.getUserId()).trim() != id) return false;
    } catch (error) {
      debugPrint('Session check unavailable: ${error.runtimeType}');
      return false;
    }

    try {
      await _storage.clearLoginResponse();
    } catch (error) {
      debugPrint('Login cleanup failed: ${error.runtimeType}');
    }
    try {
      await _storage.clearPunchInResult();
    } catch (error) {
      debugPrint('Punch cleanup failed: ${error.runtimeType}');
    }
    return true;
  }
}
