import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class RateShiftStorage {
  static const String _storageKey = 'project_rate_shifts';

  static Future<void> saveRateShift(
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final records = await getAllRateShifts();

    final index = records.indexWhere(
      (item) => item['project'] == data['project'],
    );

    if (index != -1) {
      records[index] = data;
    } else {
      records.add(data);
    }

    await prefs.setString(
      _storageKey,
      jsonEncode(records),
    );
  }

  static Future<List<Map<String, dynamic>>>
      getAllRateShifts() async {
    final prefs = await SharedPreferences.getInstance();

    final String? data = prefs.getString(_storageKey);

    if (data == null || data.isEmpty) {
      return [];
    }

    final List<dynamic> decoded = jsonDecode(data);

    return decoded
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<Map<String, dynamic>?> getProjectRateShift(
    String project,
  ) async {
    final records = await getAllRateShifts();

    for (final item in records) {
      if (item['project'] == project) {
        return item;
      }
    }

    return null;
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}