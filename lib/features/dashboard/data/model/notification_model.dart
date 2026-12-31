import 'package:dropline/features/dashboard/domain/entity/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.notificationId,
    required super.message,
    required super.title,
    required super.sendTo,
    required super.sendFrom,

    required super.date,
    required super.time,
    required super.seenFlag,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      notificationId: json['fld_notification_id']?.toString() ?? '',
      message: json['fld_message']?.toString() ?? '',
      title: json['fld_title']?.toString() ?? '',
      sendTo: json['fld_send_to']?.toString() ?? '',
      sendFrom: json['fld_send_from']?.toString() ?? '',

      date: json['fld_date']?.toString() ?? '',
      time: json['fld_time']?.toString() ?? '',
      seenFlag: json['fld_seen_flag']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fld_notification_id': notificationId,
      'fld_message': message,
      'fld_title': title,
      'fld_send_to': sendTo,
      'fld_send_from': sendFrom,

      'fld_date': date,
      'fld_time': time,
      'fld_seen_flag': seenFlag,
    };
  }
}

class NotificationResponseModel extends NotificationResponseEntity {
  const NotificationResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory NotificationResponseModel.fromJson(Map<String, dynamic> json) {
    final rawResult = json['result'];

    return NotificationResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: rawResult is List
          ? rawResult.map((item) {
              if (item is! Map) {
                throw const FormatException('Invalid notification item.');
              }

              return NotificationModel.fromJson(
                Map<String, dynamic>.from(item),
              );
            }).toList()
          : <NotificationModel>[],
    );
  }
}
