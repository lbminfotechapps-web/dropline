import '../entities/time_slot_record.dart';

abstract interface class TimeSlotRecordsRepository {
  Future<List<TimeSlotRecord>> load(TimeSlotRecordsQuery query);
}
