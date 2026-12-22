import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CountryService {
  static const String _countryKey = 'app_country_code';

  static String? _countryCode;

  static String? get countryCode => _countryCode;

  static CountryCode? countryForCode(String? code) {
    final value = code?.trim().toUpperCase() ?? '';
    if (value.isEmpty) return null;
    return CountryCode.tryFromCountryCode(value);
  }

  static String? codeForCountryName(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final country in codes) {
      if (country['name']?.trim().toLowerCase() == normalized ||
          country['code']?.toLowerCase() == normalized) {
        return country['code'];
      }
    }
    return null;
  }

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Check saved country preference.
    final savedCountry = prefs.getString(_countryKey);

    if (_isValid(savedCountry)) {
      _countryCode = savedCountry;
      return;
    }

    // 2. Detect device region.
    final deviceCountry =
        PlatformDispatcher.instance.locale.countryCode;

    if (_isValid(deviceCountry)) {
      _countryCode = deviceCountry!.toUpperCase();
      return;
    }

    // 3. Fallback to IP-based country detection.
    _countryCode = await _fetchCountryFromIp();
  }

  static Future<String?> _fetchCountryFromIp() async {
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 3),
        ),
      );

      final response = await dio.get(
        'https://ipapi.co/json/',
      );

      final country =
          response.data['country_code']?.toString();

      if (_isValid(country)) {
        return country!.toUpperCase();
      }
    } catch (_) {
      // Country detection failed.
    }

    return null;
  }

  static bool _isValid(String? code) {
    return code != null &&
        RegExp(r'^[A-Za-z]{2}$').hasMatch(code);
  }

  static Future<void> updateCountry(String code) async {
    if (!_isValid(code)) {
      throw ArgumentError('Invalid country code');
    }

    final prefs = await SharedPreferences.getInstance();

    _countryCode = code.toUpperCase();

    await prefs.setString(
      _countryKey,
      _countryCode!,
    );
  }
}
