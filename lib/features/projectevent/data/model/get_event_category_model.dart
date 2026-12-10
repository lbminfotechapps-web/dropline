import '../../domain/entities/get_event_category_entity.dart';

class EventCategoryModel extends EventCategoryEntity {
  const EventCategoryModel({
    required super.eventCategoryId,
    required super.eventCategoryName,
  });

  factory EventCategoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return EventCategoryModel(
      eventCategoryId:
          json['fld_event_category_id']?.toString() ?? '',
      eventCategoryName:
          json['fld_event_category']?.toString() ?? '',
    );
  }
}

class GetEventCategoryModel extends GetEventCategoryEntity {
  const GetEventCategoryModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory GetEventCategoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final status = json['status'] == true;
    final raw = json['result'];

    if (status && raw is! List) {
      throw const FormatException('Invalid category list');
    }

    final result = status
        ? (raw as List)
            .map(
              (e) => EventCategoryModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList()
        : <EventCategoryModel>[];

    if (result.any(
      (e) =>
          e.eventCategoryId.isEmpty ||
          e.eventCategoryName.trim().isEmpty,
    )) {
      throw const FormatException(
        'Invalid category ID or name',
      );
    }

    if (result.map((e) => e.eventCategoryId).toSet().length !=
        result.length) {
      throw const FormatException(
        'Duplicate category ID in response',
      );
    }

    return GetEventCategoryModel(
      status: status,
      message: json['message']?.toString() ?? '',
      result: result,
    );
  }
}