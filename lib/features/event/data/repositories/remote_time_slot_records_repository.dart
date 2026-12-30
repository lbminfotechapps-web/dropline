import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/time_slot_record.dart';
import '../../domain/repositories/time_slot_records_repository.dart';

class RemoteTimeSlotRecordsRepository implements TimeSlotRecordsRepository {
  const RemoteTimeSlotRecordsRepository(this._dio);

  final Dio _dio;
  void printLongLog(String text) {
    if (!kDebugMode) return;

    const chunkSize = 800;

    for (var i = 0; i < text.length; i += chunkSize) {
      final end = (i + chunkSize < text.length) ? i + chunkSize : text.length;

      debugPrint(text.substring(i, end), wrapWidth: 1024);
    }
  }

  @override
  Future<List<TimeSlotRecord>> load(TimeSlotRecordsQuery query) async {
    final fields = {
      'login_user_id': query.userId,
      'project_id': query.projectId,
      'category_id': query.categoryId,
      'event_id': query.eventId,
      'date': query.date,
      'sort_by': query.sortBy,
      'building_id': query.buildingId,
      'level_id': query.levelId,
      'apartment_id': query.apartmentId,
      'room_id': query.roomId,
      'record_type': query.recordType,
      'inpunch_id': query.inpunchId,
    };

    if (kDebugMode) {
      debugPrint('POST ${ApiClient.getProjectTimeSlotFiles}');
      printLongLog('Request fields: $fields');
    }

    try {
      final response = await _dio.post<dynamic>(
        ApiClient.getProjectTimeSlotFiles,
        data: FormData.fromMap(fields),
      );

      final body = response.data;

      if (kDebugMode) {
        debugPrint('Response HTTP status: ${response.statusCode}');

        // Format JSON for easier reading when possible.
        try {
          final decoded = body is String ? jsonDecode(body) : body;
          final formatted = const JsonEncoder.withIndent('  ').convert(decoded);
          printLongLog('Response body:\n$formatted');
        } catch (_) {
          // The server response may not be valid JSON.
          printLongLog('Response body:\n$body');
        }
      }

      final data = body is String ? jsonDecode(body) : body;

      if (data is! Map) {
        throw const FormatException('Invalid records response.');
      }

      if (data['status'] != true) {
        throw Exception(data['message'] ?? 'Unable to load records.');
      }

      final result = data['result'];

      if (result is! Map || result['events'] is! List) {
        throw const FormatException('Missing records list.');
      }

      return [
        for (final event in result['events'] as List)
          ..._parseEvent(
            event,
            result['date'],
            result['area_event_det'],
            result['fld_time'],
          ),
      ];
    } on DioException catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Dio error type: ${e.type}');
        debugPrint('Dio error message: ${e.message}');
        debugPrint('HTTP status: ${e.response?.statusCode}');
        printLongLog('Error response: ${e.response?.data}');
        printLongLog('Stack trace:\n$stackTrace');
      }

      rethrow;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Records error: $e');
        printLongLog('Stack trace:\n$stackTrace');
      }

      rethrow;
    }
  }

  Iterable<TimeSlotRecord> _parseEvent(
    dynamic event,
    dynamic resultDate,
    Object? resultAreaEventDetails,
    Object? resultTime,
  ) sync* {
    if (event is! Map) throw const FormatException('Invalid event record.');
    final eventId = _text(event['event_id']);
    final projectId = _text(event['project_id']);
    final categoryId = _text(event['category_id']);
    final eventChoiceId = _text(event['event_category_event_id']);
    final areaEventDetails = _firstDetails(
      event['area_event_det'],
      _formatAreaEventDetails(resultAreaEventDetails),
    );
    final date = DateTime.tryParse(_text(event['date'] ?? resultDate));
    if (eventId.isEmpty || projectId.isEmpty || date == null) {
      throw const FormatException('Missing event ID, project ID or date.');
    }

    for (final file in _items(event['files'])) {
      final type = switch (_text(file['type']).toUpperCase()) {
        'IMAGE' || 'PHOTO' => TimeSlotRecordType.photo,
        'PDF' => TimeSlotRecordType.pdf,
        'AUDIO' || 'RECORDING' || 'VOICE' => TimeSlotRecordType.audio,
        _ => null,
      };
      if (type == null) continue;
      final url = Uri.tryParse(_text(file['file_url']));
      yield TimeSlotRecord(
        id: '$projectId:$eventId:file:${_text(file['file_id'])}',
        sourceId: _text(file['file_id']),
        projectId: projectId,
        projectName: _text(event['project_name']),
        createdBy: _text(file['created_by']),
        subCompanyName: _text(file['sub_company_name']),
        type: type,
        date: _recordDate(file, event, date, resultTime),
        categoryId: categoryId,
        eventChoiceId: eventChoiceId,
        name: _text(file['file_name']),
        areaEventDetails: _firstDetails(
          file['area_event_det'],
          areaEventDetails,
        ),
        fileUrl:
            url != null &&
                (url.scheme == 'http' || url.scheme == 'https') &&
                url.host.isNotEmpty
            ? url
            : null,
      );
    }
    for (final note in _items(event['notes'])) {
      yield TimeSlotRecord(
        id: '$projectId:$eventId:note:${_text(note['note_id'])}',
        sourceId: _text(note['note_id']),
        projectId: projectId,
        projectName: _text(event['project_name']),
        createdBy: _text(note['created_by']),
        subCompanyName: _text(note['sub_company_name']),
        type: TimeSlotRecordType.note,
        date: _recordDate(note, event, date, resultTime),
        categoryId: categoryId,
        eventChoiceId: eventChoiceId,
        name: 'Note',
        note: _text(note['note']),
        areaEventDetails: _firstDetails(
          note['area_event_det'],
          areaEventDetails,
        ),
      );
    }
  }

  DateTime _recordDate(
    Map item,
    Map event,
    DateTime fallback,
    Object? resultTime,
  ) {
    final date = DateTime.tryParse(_text(item['created_date'])) ?? fallback;
    for (final value in [item['fld_time'], event['fld_time'], resultTime]) {
      final match = RegExp(
        r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$',
      ).firstMatch(_text(value).trim());
      if (match == null) continue;
      final hour = int.parse(match[1]!);
      final minute = int.parse(match[2]!);
      final second = int.parse(match[3] ?? '0');
      if (hour > 23 || minute > 59 || second > 59) continue;
      return DateTime(date.year, date.month, date.day, hour, minute, second);
    }
    return date;
  }

  Iterable<Map> _items(dynamic value) {
    if (value == null) return const [];
    if (value is! List) throw const FormatException('Invalid event items.');
    return value.cast<Map>();
  }

  String _firstDetails(Object? value, String fallback) {
    final details = _formatAreaEventDetails(value);
    return details.isEmpty ? fallback : details;
  }

  String _formatAreaEventDetails(Object? value) {
    if (value is Map) {
      return value.entries
          .map((entry) {
            final details = _formatAreaEventDetails(entry.value);
            if (details.isEmpty) return '';
            final label = entry.key.toString().replaceAll('_', ' ').trim();
            return label.isEmpty ? details : '$label: $details';
          })
          .where((line) => line.isNotEmpty)
          .join('\n');
    }
    if (value is List) {
      return value
          .map(_formatAreaEventDetails)
          .where((line) => line.isNotEmpty)
          .join('\n');
    }
    return _text(value).trim();
  }

  String _text(dynamic value) => value?.toString() ?? '';

  Future<void> updateRecord({
    required String loginUserId,
    required String fileNoteId,
    required String note,
    required String type,
    String? filePath,
    String? fileName,
  }) async {
    if (loginUserId.trim().isEmpty) {
      throw ArgumentError('Login user ID is required.');
    }

    if (fileNoteId.trim().isEmpty) {
      throw ArgumentError('File or note ID is required.');
    }

    // Ensure the API receives exactly "Note" or "File".
    final normalizedType = switch (type.trim().toLowerCase()) {
      'note' => 'Note',
      'file' => 'File',
      _ => throw ArgumentError('Type must be Note or File.'),
    };

    try {
      final fields = <String, dynamic>{
        'login_user_id': loginUserId,
        'file_note_id': fileNoteId,
        'type': normalizedType,
        'note': normalizedType == 'Note' ? note : '',
      };

      if (normalizedType == 'File') {
        if (filePath == null || filePath.trim().isEmpty) {
          throw ArgumentError('File path is required for a file update.');
        }
        fields['file'] = await MultipartFile.fromFile(
          filePath,
          filename: fileName == null || fileName.trim().isEmpty ? null : fileName,
        );
      }

      if (kDebugMode) {
        debugPrint('POST ${ApiClient.updateRecordFile}');
        debugPrint('login_user_id: $loginUserId');
        debugPrint('file_note_id: $fileNoteId');
        debugPrint('type: $normalizedType');
        debugPrint('note: ${fields['note']}');
        if (fields['file'] case final MultipartFile file) {
          debugPrint('file: ${file.filename}');
        }
      }

      final response = await _dio.post<dynamic>(
        ApiClient.updateRecordFile,
        data: FormData.fromMap(fields),
      );

      final body = response.data;
      final data = body is String ? jsonDecode(body) : body;

      if (kDebugMode) {
        debugPrint('Update HTTP status: ${response.statusCode}');
        printLongLog('Update response: $data');
      }

      if (data is! Map) {
        throw const FormatException('Invalid update response.');
      }

      // Assumes your API returns a boolean status and a message.
      if (data['status'] != true) {
        throw Exception(data['message'] ?? 'Unable to update record.');
      }
    } on DioException catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Update Dio error type: ${e.type}');
        debugPrint('Update Dio error: ${e.message}');
        debugPrint('HTTP status: ${e.response?.statusCode}');
        printLongLog('Error response: ${e.response?.data}');
        printLongLog('Stack trace:\n$stackTrace');
      }
      rethrow;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Update record error: $e');
        printLongLog('Stack trace:\n$stackTrace');
      }
      rethrow;
    }
  }
}
