import 'package:dio/dio.dart';
import 'package:dropline/features/event/data/repositories/remote_time_slot_records_repository.dart';
import 'package:dropline/features/event/domain/entities/time_slot_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sends each selected hierarchy ID in the records request', () async {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        final fields = Map<String, String>.fromEntries((request.data as FormData).fields);
        expect(fields['building_id'], '22');
        expect(fields['level_id'], '63');
        expect(fields['apartment_id'], '24');
        expect(fields['room_id'], '5');
        handler.resolve(Response(requestOptions: request, data: {
          'status': true,
          'result': {'events': []},
        }));
      }));

    await RemoteTimeSlotRecordsRepository(dio).load(const TimeSlotRecordsQuery(
      userId: '14',
      buildingId: '22',
      levelId: '63',
      apartmentId: '24',
      roomId: '5',
    ));
  });
}
