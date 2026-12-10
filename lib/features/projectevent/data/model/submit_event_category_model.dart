import '../../domain/entities/submit_event_category_entity.dart';

class SubmitEventCategoryModel
    extends SubmitEventCategoryEntity {

  const SubmitEventCategoryModel({
    required super.status,
    required super.message,
  });

  factory SubmitEventCategoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SubmitEventCategoryModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
    );
  }
}