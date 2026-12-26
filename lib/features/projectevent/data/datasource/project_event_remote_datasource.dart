import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/submit_event_data_entity.dart';

import '../model/get_event_category_model.dart';
import '../model/submit_event_category_model.dart';
import '../model/submit_event_data_model.dart';

abstract class ProjectEventRemoteDatasource {
  Future<SubmitEventCategoryModel> submitEventCategory({
    required String loginUserId,
    required String projectId,
    required String eventCategoryName,
  });

  Future<GetEventCategoryModel> getEventCategory({
    required String loginUserId,
    required String projectId,
  });

  Future<SubmitEventDataModel> submitEventData({
    required String loginUserId,
    required String projectId,
    required List<EventDataItem> eventData,
  });

  Future<void> updateProjectEvent({
    required String loginUserId,
    required String eventId,
    required String eventName,
  });

  Future<void> deleteProjectEvent({
    required String loginUserId,
    required String eventId,
  });
}

class ProjectEventRemoteDatasourceImpl implements ProjectEventRemoteDatasource {
  final Dio dio;

  ProjectEventRemoteDatasourceImpl(this.dio);

  // Common API POST method
  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, String> params,
  ) async {
    final url = '${ApiClient.baseUrl}$endpoint';

    try {
      if (kDebugMode) {
        debugPrint('API POST: $url');
      }

      final response = await dio.post(
        url,
        data: params,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (kDebugMode) {
        debugPrint('API STATUS: ${response.statusCode}');
      }

      final data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;

      if (data is! Map) {
        throw const FormatException('Invalid server response');
      }

      return Map<String, dynamic>.from(data);
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('API ERROR: ${e.type}');
        debugPrint('API STATUS: ${e.response?.statusCode}');
      }

      final data = e.response?.data;

      if (data is Map && data['message'] != null) {
        throw Exception(data['message'].toString());
      }

      throw Exception(e.message ?? 'Network request failed');
    }
  }

  // ==========================================
  // SUBMIT EVENT CATEGORY
  // ==========================================

  @override
  Future<SubmitEventCategoryModel> submitEventCategory({
    required String loginUserId,
    required String projectId,
    required String eventCategoryName,
  }) async {
    final data = await _post(ApiClient.submit_event_category, {
      'login_user_id': loginUserId,
      'project_id': projectId,
      'event_category_name': eventCategoryName,
    });

    return SubmitEventCategoryModel.fromJson(data);
  }

  // ==========================================
  // GET EVENT CATEGORY
  // ==========================================

  @override
  Future<GetEventCategoryModel> getEventCategory({
    required String loginUserId,
    required String projectId,
  }) async {
    final data = await _post(ApiClient.get_event_category, {
      'login_user_id': loginUserId,
      'project_id': projectId,
    });
    print('user id $loginUserId');
    print('project id $projectId');

    return GetEventCategoryModel.fromJson(data);
  }

  // ==========================================
  // SUBMIT EVENT DATA
  // ==========================================

  @override
  Future<SubmitEventDataModel> submitEventData({
    required String loginUserId,
    required String projectId,
    required List<EventDataItem> eventData,
  }) async {
    final eventDataArr = eventData.map(EventDataItemModel.toJson).toList();

    final params = {
      'login_user_id': loginUserId,
      'project_id': projectId,
      'event_data_arr': jsonEncode(eventDataArr),
    };

    if (kDebugMode) {
      debugPrint('Submitting ${eventDataArr.length} events');
    }

    final data = await _post(ApiClient.submit_event_data, params);

    return SubmitEventDataModel.fromJson(data);
  }



@override
Future<void> deleteProjectEvent({
  required String loginUserId,
  required String eventId,
}) async {
  final requestData = <String, String>{
    'login_user_id': loginUserId,
    'pro_event_det_id': eventId,
  };

  try {
    if (kDebugMode) {
      debugPrint('Delete event request: $requestData');
    }

    final data = await _post(
      ApiClient.deleteProjectevent,
      requestData,
    );

    if (kDebugMode) {
      debugPrint('Delete event response: $data');
    }

    if (data['status'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Failed to delete project event',
      );
    }
  } catch (e, stackTrace) {
    if (kDebugMode) {
      debugPrint('Delete event error: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    rethrow;
  }
}

@override
Future<void> updateProjectEvent({
  required String loginUserId,
  required String eventId,
  required String eventName,
}) async {
  final requestData = <String, String>{
    'login_user_id': loginUserId,
    'pro_event_det_id': eventId,
    'event_name': eventName,
  };

  try {
    if (kDebugMode) {
      debugPrint('Update event request: $requestData');
    }

    final data = await _post(
      ApiClient.updateProjectevent,
      requestData,
    );

    if (kDebugMode) {
      debugPrint('Update event response: $data');
    }

    if (data['status'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Failed to update project event',
      );
    }
  } catch (e, stackTrace) {
    if (kDebugMode) {
      debugPrint('Update event error: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    rethrow;
  }
}
}
