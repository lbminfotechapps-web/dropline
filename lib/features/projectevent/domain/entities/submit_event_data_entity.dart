class EventDataItem {
  final String eventCategoryId;
  final String eventName;

  const EventDataItem({
    required this.eventCategoryId,
    required this.eventName,
  });
}

class SubmitEventDataEntity {
  final bool status;
  final String message;

  const SubmitEventDataEntity({
    required this.status,
    required this.message,
  });
}