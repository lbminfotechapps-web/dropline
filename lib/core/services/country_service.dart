import 'dart:async';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'package:intl/intl.dart';
import 'package:intl/number_symbols_data.dart'
    show numberFormatSymbols;

class CountryService {
  CountryService._();

  static String? _countryCode;

  /// Two-letter country code, for example IN, GB or US.
  ///
  /// Returns null when detection has not completed or has failed.
  static String? get countryCode => _countryCode;

  /// Returns the currency symbol for the detected country.
  ///
  /// Returns ¤ if a suitable country or locale is unavailable.
  static String get currencySymbol {
    final code = _countryCode?.trim().toUpperCase() ?? '';

    if (code.isEmpty) {
      return '¤';
    }

    final englishLocale = 'en_$code';

    final matchingLocales = numberFormatSymbols.keys.where(
      (locale) =>
          locale.contains('_') &&
          locale.split('_').last.toUpperCase() == code,
    );

    final String? locale;

    if (numberFormatSymbols.containsKey(englishLocale)) {
      locale = englishLocale;
    } else {
      locale = matchingLocales.isNotEmpty
          ? matchingLocales.first
          : null;
    }

    if (locale == null) {
      return '¤';
    }

    try {
      return NumberFormat.simpleCurrency(
        locale: locale,
      ).currencySymbol;
    } catch (e) {
      debugPrint(
        'CountryService: currency lookup failed: $e',
      );

      return '¤';
    }
  }

  /// Converts a two-letter country code into a country-picker object.
  static CountryCode? countryForCode(String? code) {
    final value = code?.trim().toUpperCase() ?? '';

    if (value.isEmpty) {
      return null;
    }

    return CountryCode.tryFromCountryCode(value);
  }

  /// Finds a country code from its name or code.
  static String? codeForCountryName(String name) {
    final normalized = name.trim().toLowerCase();

    if (normalized.isEmpty) {
      return null;
    }

    if (normalized == 'india') return 'IN';

    for (final country in codes) {
      final countryName =
          country['name']?.trim().toLowerCase();

      final countryCode =
          country['code']?.trim().toLowerCase();

      if (countryName == normalized ||
          countryCode == normalized) {
        return country['code'];
      }
    }

    return null;
  }

  /// Detects the user's current country from device location.
  ///
  /// Returns the two-letter country code when successful.
  /// Returns null if permission, location or geocoding fails.
  static Future<String?> initialize() async {
    // Do not retain an old country if this detection fails.
    _countryCode = null;

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      debugPrint(
        'CountryService: this implementation supports '
        'Android and iOS only.',
      );

      return null;
    }

    try {
      // 1. Check whether location services are enabled.
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint(
          'CountryService: location services are disabled.',
        );

        return null;
      }

      // 2. Check and request location permission.
      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        debugPrint(
          'CountryService: location permission denied.',
        );

        return null;
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint(
          'CountryService: location permission permanently denied. '
          'The user can enable it in app settings.',
        );

        return null;
      }

      // 3. Get a fresh position, with a timeout.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );

      debugPrint(
        'CountryService: location received.',
      );

      // 4. Convert the coordinates to a country.
      return await _detectFromCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      debugPrint(
        'CountryService: location or geocoding timed out.',
      );

      return null;
    } catch (e) {
      debugPrint(
        'CountryService: country detection failed: $e',
      );

      return null;
    }
  }

  static Future<String?> _detectFromCoordinates({
    required double latitude,
    required double longitude,
  }) async {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        (latitude == 0 && longitude == 0)) {
      debugPrint(
        'CountryService: invalid coordinates.',
      );

      return null;
    }

   final geocoding = Geocoding();

final placemarks = await geocoding
    .placemarkFromCoordinates(
      latitude,
      longitude,
    )
    .timeout(
      const Duration(seconds: 10),
    );

    for (final place in placemarks) {
      final code =
          place.isoCountryCode?.trim().toUpperCase();

      if (_isValid(code)) {
        _countryCode = code;

        debugPrint(
          'CountryService: detected country code = $_countryCode',
        );

        return _countryCode;
      }
    }

    debugPrint(
      'CountryService: no country found for the location.',
    );

    return null;
  }

  static bool _isValid(String? code) {
    if (code == null) {
      return false;
    }

    return RegExp(r'^[A-Z]{2}$').hasMatch(code);
  }
}
