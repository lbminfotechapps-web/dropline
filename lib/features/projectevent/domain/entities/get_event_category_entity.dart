class EventCategoryEntity {
  final String eventCategoryId;
  final String eventCategoryName;

  const EventCategoryEntity({
    required this.eventCategoryId,
    required this.eventCategoryName,
  });
}

class GetEventCategoryEntity {
  final bool status;
  final String message;
  final List<EventCategoryEntity> result;

  const GetEventCategoryEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}