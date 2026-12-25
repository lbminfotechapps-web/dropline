import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/event_choice.dart';
import '../../domain/entities/event_category.dart';

class CategoryEventsRemoteDataSource {
  const CategoryEventsRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<EventCategory>> getCategories({
    required String userId,
    required String projectId,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiClient.getEventCategory,
      data: FormData.fromMap({
        'login_user_id': userId,
        'project_id': projectId,
        'category_name': '',
      }),
    );
    return _result(response.data, 'categories').map((item) {
      final id = item['fld_event_category_id']?.toString().trim() ?? '';
      final name = item['fld_event_category']?.toString().trim() ?? '';
      if (id.isEmpty || name.isEmpty) {
        throw const FormatException('Missing category ID or name.');
      }
      return EventCategory(id, name, const []);
    }).toList();
  }

  Future<List<EventChoice>> getEvents({
    required String userId,
    required String projectId,
    required String categoryId,
  }) async {
    const endpoint = ApiClient.getEventCategoryWise;
    final parameters = {
      'login_user_id': userId,
      'project_id': projectId,
      'category_id': categoryId,
    };
    if (kDebugMode) {
      debugPrint('POST $endpoint parameters:');
      for (final entry in parameters.entries) {
        debugPrint('Key: ${entry.key} | Value: ${entry.value}');
      }
    }

    final Response<dynamic> response;
    try {
      response = await _dio.post<dynamic>(
        endpoint,
        data: FormData.fromMap(parameters),
      );
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'POST ${error.requestOptions.uri} failed '
          '(${error.type}): ${error.message}',
        );
        if (error.response case final failure?) {
          debugPrint('HTTP ${failure.statusCode} response: ${failure.data}');
        }
      }
      rethrow;
    }
    if (kDebugMode) {
      debugPrint(
        'POST $endpoint HTTP ${response.statusCode} response: ${response.data}',
      );
    }
    final data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (data is Map &&
        data['status'] == false &&
        RegExp(
          r'^(records? not found|no (records?|events?)( found)?|events? not found)[.!]?$',
          caseSensitive: false,
        ).hasMatch((data['message']?.toString() ?? '').trim())) {
      return [];
    }
    return _result(data, 'events').map((item) {
      final id = item['fld_pro_event_det_id']?.toString().trim() ?? '';
      final name = item['fld_event_name']?.toString().trim() ?? '';

      final eventCatId = item['fld_event_category_id']?.toString().trim() ?? '';
      final projectId = item['fld_project_id']?.toString().trim() ?? '';
      final catDefault = item['fld_is_default']?.toString().trim() ?? '';

      if (id.isEmpty || name.isEmpty) {
        throw const FormatException('Missing event ID or name.');
      }
      return EventChoice(id, name, eventCatId, projectId, catDefault);
    }).toList();
  }

  List<Map> _result(dynamic body, String label) {
    final data = body is String ? jsonDecode(body) : body;
    if (data is! Map) {
      throw FormatException('Invalid $label response.');
    }
    if (data['status'] != true) {
      throw Exception(data['message'] ?? 'Unable to load $label.');
    }
    final result = data['result'];
    if (result is! List) {
      throw FormatException('Missing $label list.');
    }
    return result.map<Map>((item) {
      if (item is! Map) {
        throw FormatException('Invalid entry in $label list.');
      }
      return item;
    }).toList();
  }
}
