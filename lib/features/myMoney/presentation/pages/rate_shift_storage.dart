import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class RateShiftStorage {
  static const String _storageKey = 'project_rate_shifts';
  static String _formKey(String userId, String projectId) =>
      'rate_shift_form_${jsonEncode([userId, projectId])}';

  static Future<Map<String, dynamic>?> getProjectForm(
    String userId,
    String projectId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_formKey(userId, projectId));
    if (data == null) return null;
    return Map<String, dynamic>.from(jsonDecode(data) as Map);
  }

  static Future<void> saveProjectForm(
    String userId,
    String projectId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_formKey(userId, projectId), jsonEncode(data))) {
      throw StateError('Could not save rate and shift locally.');
    }
  }

  static Future<void> saveRateShift(Map<String, dynamic> data) async {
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

    await prefs.setString(_storageKey, jsonEncode(records));
  }

  static Future<List<Map<String, dynamic>>> getAllRateShifts() async {
    final prefs = await SharedPreferences.getInstance();

    final String? data = prefs.getString(_storageKey);

    if (data == null || data.isEmpty) {
      return [];
    }

    final List<dynamic> decoded = jsonDecode(data);

    return decoded.map((item) => Map<String, dynamic>.from(item)).toList();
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
