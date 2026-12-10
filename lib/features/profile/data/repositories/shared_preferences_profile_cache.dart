import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/saved_profile.dart';
import '../../domain/repositories/profile_cache.dart';
import '../models/profile_update_model.dart';

class SharedPreferencesProfileCache implements ProfileCache {
  const SharedPreferencesProfileCache();

  String _key(String userId) =>
      'saved_profile_v1_${Uri.encodeComponent(userId)}';

  @override
  Future<SavedProfile?> read(String userId) async {
    if (userId.isEmpty) return null;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.get(_key(userId));
    if (raw is! String) return null;

    final Object? data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (data is! Map<String, dynamic> || data['login_user_id'] != userId) {
      return null;
    }

    return SavedProfile(
      update: ProfileUpdateModel.fromFields(data),
      countryName: data['country_name']?.toString() ?? '',
      jobTradeName: data['job_trade_name']?.toString() ?? '',
      addressCountryName: data['address_country_name']?.toString() ?? '',
    );
  }

  @override
  Future<void> write(SavedProfile profile) async {
    final update = profile.update;
    final preferences = await SharedPreferences.getInstance();
    final stored = await preferences.setString(
      _key(update.userId),
      jsonEncode({
        ...ProfileUpdateModel.toFields(update),
        'country_name': profile.countryName,
        'job_trade_name': profile.jobTradeName,
        'address_country_name': profile.addressCountryName,
        'photo_path': update.details.photoPath,
      }),
    );
    if (!stored) throw StateError('Unable to cache your profile.');
  }
}
