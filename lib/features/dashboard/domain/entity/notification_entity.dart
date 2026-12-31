class NotificationEntity {
  final String notificationId;
  final String message;
  final String title;
  final String sendTo;
  final String sendFrom;

  final String date;
  final String time;
  final String seenFlag;

  const NotificationEntity({
    required this.notificationId,
    required this.message,
    required this.title,
    required this.sendTo,
    required this.sendFrom,
    required this.date,
    required this.time,
    required this.seenFlag,
  });
}

class NotificationResponseEntity {
  final bool status;
  final String message;
  final List<NotificationEntity> result;

  const NotificationResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}
