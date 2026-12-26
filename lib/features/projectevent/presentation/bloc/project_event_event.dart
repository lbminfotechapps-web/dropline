import '../../domain/entities/submit_event_data_entity.dart';

abstract class ProjectEventEvent {
  const ProjectEventEvent();
}

// Submit Event Category
class SubmitEventCategoryEvent extends ProjectEventEvent {
  final String loginUserId;
  final String projectId;
  final String eventCategoryName;

  const SubmitEventCategoryEvent({
    required this.loginUserId,
    required this.projectId,
    required this.eventCategoryName,
  });
}

// Get Event Category
class GetEventCategoryEvent extends ProjectEventEvent {
  final String loginUserId;
  final String projectId;

  const GetEventCategoryEvent({
    required this.loginUserId,
    required this.projectId,
  });
}

// Submit Event Data
class SubmitEventDataEvent extends ProjectEventEvent {
  final String loginUserId;
  final String projectId;
  final List<EventDataItem> eventData;

  SubmitEventDataEvent({
    required this.loginUserId,
    required this.projectId,
    required List<EventDataItem> eventData,
  }) : eventData = List.unmodifiable(eventData);
}

class UpdateProjectEvent extends ProjectEventEvent {
  final String loginUserId;
  final String eventId;
  final String eventName;

  const UpdateProjectEvent({
    required this.loginUserId,
    required this.eventId,
    required this.eventName,
  });
}

class DeleteProjectEvent extends ProjectEventEvent {
  final String loginUserId;
  final String eventId;

  const DeleteProjectEvent({required this.loginUserId, required this.eventId});
}
