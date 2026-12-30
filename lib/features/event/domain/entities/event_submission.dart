import 'event_draft_scope.dart';

class EventSubmission {
  const EventSubmission({
    required this.scope,
    this.inpunchId = '',
    this.areaIds,
    this.categoryId,
    this.eventId,
    required this.notes,
    required this.attachments,
  });

  final EventDraftScope scope;
  final String inpunchId;
  final List<String>? areaIds;
  final String? categoryId;
  final String? eventId;
  final List<String> notes;
  final List<EventSubmissionAttachment> attachments;
}

class EventSubmissionAttachment {
  const EventSubmissionAttachment({required this.path, required this.name});

  final String path;
  final String name;
}
