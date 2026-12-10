import '../../domain/entities/submit_event_data_entity.dart';

class SubmitEventDataModel extends SubmitEventDataEntity {
  const SubmitEventDataModel({
    required super.status,
    required super.message,
  });

  factory SubmitEventDataModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmitEventDataModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
    );
  }
}

class EventDataItemModel {
  static Map<String, String> toJson(EventDataItem item) {
    return {
      'event_category_id': item.eventCategoryId,
      'event_name': item.eventName,
    };
  }
}