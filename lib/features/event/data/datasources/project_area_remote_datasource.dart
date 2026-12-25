import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/event_area.dart';

class ProjectAreaRemoteDataSource {
  const ProjectAreaRemoteDataSource(this._dio);

  final Dio _dio;

  static const _levels = [
    ('buildings', 'building_id', 'building_name'),
    ('levels', 'level_id', 'level_name'),
    ('apartments', 'apartment_id', 'apartment_name'),
    ('rooms', 'room_id', 'room_name'),
  ];

  Future<List<EventArea>> getProjectAreas({
    required String userId,
    required String projectId,
  }) async {
    const endpoint = ApiClient.getProjectArea;
    final parameters = {'login_user_id': userId, 'project_id': projectId};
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
        final failure = error.response;
        debugPrint(
          'POST $endpoint failed at ${error.requestOptions.uri}: '
          '${error.type} ${error.message}',
        );
        if (failure != null) {
          debugPrint(
            'POST $endpoint response (${failure.statusCode}): '
            '${failure.data}',
          );
        }
      }
      rethrow;
    }
    if (kDebugMode) {
      debugPrint(
        'POST ${response.requestOptions.uri} response (${response.statusCode}): '
        '${response.data}',
      );
    }
    final body = response.data;
    final data = body is String ? jsonDecode(body) : body;
    if (data is! Map) {
      throw const FormatException('Invalid project area response.');
    }
    if (data['status'] != true) {
      throw Exception(data['message'] ?? 'Unable to load project areas.');
    }
    final result = data['result'];
    if (result is! Map) {
      throw const FormatException('Missing project area details.');
    }

    final areas = <EventArea>[];
    _readAreas(result, depth: 0, areas: areas);
    if (kDebugMode) debugPrint('POST $endpoint loaded ${areas.length} areas.');
    return areas;
  }

  void _readAreas(
    Map parent, {
    required int depth,
    required List<EventArea> areas,
    String? parentKey,
  }) {
    final (collection, idField, nameField) = _levels[depth];
    final children = parent[collection];
    if (children == null && depth > 0) return;
    if (children is! List) {
      throw FormatException('Invalid project area list for $collection.');
    }

    for (final child in children) {
      if (child is! Map) {
        throw FormatException('Invalid project area entry in $collection.');
      }
      final id = child[idField]?.toString().trim() ?? '';
      final name = child[nameField]?.toString().trim() ?? '';
      final isRoom = depth == _levels.length - 1;
      // The API may return placeholder entries, including a building with an
      // ID but no name, before the actual areas.
      if (name.isEmpty) continue;
      final directDetailId = child['area_detail_id']?.toString().trim();
      final placeholderDetails = _placeholderDetailIds(child, depth + 1);
      final areaDetailId = directDetailId != null && directDetailId.isNotEmpty
          ? directDetailId
          : placeholderDetails.length == 1
          ? placeholderDetails.single
          : null;
      if (id.isEmpty ||
          name.isEmpty ||
          (isRoom && (areaDetailId ?? '').isEmpty)) {
        throw FormatException('Missing project area fields in $collection.');
      }
      final key =
          '${parentKey ?? ''}/$collection:${isRoom ? areaDetailId : id}';
      areas.add(
        EventArea(
          id: id,
          name: name,
          parentId: parentKey,
          hierarchyKey: key,
          areaDetailId: areaDetailId,
        ),
      );
      if (!isRoom) {
        _readAreas(child, depth: depth + 1, areas: areas, parentKey: key);
      }
    }
  }

  Set<String> _placeholderDetailIds(Map parent, int depth) {
    if (depth >= _levels.length) return {};
    final (collection, _, nameField) = _levels[depth];
    final children = parent[collection];
    if (children is! List) return {};
    final ids = <String>{};
    for (final child in children) {
      if (child is! Map) continue;
      final name = child[nameField]?.toString().trim() ?? '';
      if (name.isNotEmpty) continue;
      final detailId = child['area_detail_id']?.toString().trim() ?? '';
      if (detailId.isNotEmpty) ids.add(detailId);
      ids.addAll(_placeholderDetailIds(child, depth + 1));
    }
    return ids;
  }
}
