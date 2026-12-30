enum TimeSlotRecordType { note, photo, pdf, audio }

class TimeSlotRecord {
  const TimeSlotRecord({
    required this.id,
    required this.projectId,
    required this.type,
    required this.date,
    required this.categoryId,
    required this.eventChoiceId,
    this.eventId = '',
    this.sourceId = '',
    this.projectName = '',
    this.timeSlotId = '',
    this.time = '',
    this.userId = '',
    this.name = '',
    this.note = '',
    this.areaEventDetails = '',
    this.createdBy = '',
    this.subCompanyName = '',
    this.fileUrl,
  });

  final String id;
  final String projectId;
  final TimeSlotRecordType type;
  final DateTime date;
  final String categoryId;
  final String eventChoiceId;

  final String eventId;
  final String sourceId;
  final String projectName;
  final String timeSlotId;
  final String time;
  final String userId;

  final String name;
  final String note;
  final String areaEventDetails;
  final String createdBy;
  final String subCompanyName;
  final Uri? fileUrl;

  String get uniqueId => '$eventId-${type.name}-$id';
}

class TimeSlotRecordsQuery {
  const TimeSlotRecordsQuery({
    required this.userId,
    this.projectId = '',
    this.categoryId = '',
    this.eventId = '',
    this.date = '',
    this.sortBy = '',
    this.buildingId = '',
    this.levelId = '',
    this.apartmentId = '',
    this.roomId = '',
    this.recordType = '',
    this.inpunchId = '',
  });

  final String userId;
  final String projectId;
  final String categoryId;
  final String eventId;
  final String date;
  final String sortBy;
  final String buildingId;
  final String levelId;
  final String apartmentId;
  final String roomId;
  final String recordType;
  final String inpunchId;
}
