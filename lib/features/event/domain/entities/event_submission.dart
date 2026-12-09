import 'event_draft_scope.dart';

class EventSubmission {
  const EventSubmission({
    required this.scope,
    required this.areaIds,
    required this.categoryId,
    required this.eventId,
    required this.notes,
    required this.attachments,
  });

  final EventDraftScope scope;
  final List<String> areaIds;
  final String categoryId;
  final String eventId;
  final List<String> notes;
  final List<EventSubmissionAttachment> attachments;
}

class EventSubmissionAttachment {
  const EventSubmissionAttachment({required this.path, required this.name});

  final String path;
  final String name;
}
