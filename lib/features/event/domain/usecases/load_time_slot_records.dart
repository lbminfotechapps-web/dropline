import '../entities/time_slot_record.dart';
import '../repositories/time_slot_records_repository.dart';

class LoadTimeSlotRecords {
  const LoadTimeSlotRecords(this._repository);

  final TimeSlotRecordsRepository _repository;

  Future<List<TimeSlotRecord>> call(TimeSlotRecordsQuery query) =>
      _repository.load(query);
}
