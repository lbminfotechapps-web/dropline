import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/event_submission.dart';
import '../../domain/repositories/event_submission_repository.dart';

class RemoteEventSubmissionRepository implements EventSubmissionRepository {
  const RemoteEventSubmissionRepository(this._dio);

  final Dio _dio;

  @override
  Future<void> save(EventSubmission submission) async {
    final areaIds = submission.areaIds;
    const areaFields = ['building_id', 'level_id', 'apprtment_id', 'room_id'];
    final form = FormData.fromMap({
      'user_id': submission.scope.userId,
      'inpunch_id': submission.inpunchId,
      'project_id': submission.scope.projectId,
      'time_slot_id': submission.scope.timeSlotId,
      'note': jsonEncode(submission.notes),
      if (areaIds != null)
        for (var index = 0; index < areaFields.length; index++)
          areaFields[index]: index < areaIds.length ? areaIds[index] : '',
      if (submission.categoryId != null)
        'event_category_id': submission.categoryId,
      if (submission.eventId != null) 'event_id': submission.eventId,
    });
    for (final attachment in submission.attachments) {
      final file = await MultipartFile.fromFile(
        attachment.path,
        filename: attachment.name,
      );
      form.files.add(MapEntry('items[]', file));
    }

    if (kDebugMode) {
      debugPrint('POST ${ApiClient.saveTimeSlotData} parameters:');
      for (final field in form.fields) {
        debugPrint('Key: ${field.key} | Value: ${field.value}');
      }
      for (final file in form.files) {
        debugPrint('Key: ${file.key} | Value: ${file.value.filename}');
      }
    }

    final response = await _dio.post<dynamic>(
      ApiClient.saveTimeSlotData,
      data: form,
    );
    final body = response.data;
    final data = body is String ? jsonDecode(body) : body;
    if (data is! Map) {
      throw const FormatException('Invalid save time slot response.');
    }
    if (![true, 1, '1'].contains(data['status'])) {
      throw Exception(data['message'] ?? 'Unable to save time slot data.');
    }
  }
}
