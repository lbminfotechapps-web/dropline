import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dropline/features/event/data/repositories/remote_time_slot_records_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sends note text or an edited file with its filename', () async {
    final directory = await Directory.systemTemp.createTemp('record_update_test_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/edited.pdf');
    await file.writeAsBytes([1, 2, 3]);
    var calls = 0;
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      final form = request.data as FormData;
      final fields = Map<String, String>.fromEntries(form.fields);
      expect(fields['login_user_id'], '14');
      expect(fields['file_note_id'], '28');
      if (calls++ == 0) {
        expect(fields['type'], 'Note');
        expect(fields['note'], 'Updated note');
        expect(form.files, isEmpty);
      } else {
        expect(fields['type'], 'File');
        expect(fields['note'], '');
        expect(form.files.single.key, 'file');
        expect(form.files.single.value.filename, 'original.pdf');
        expect(form.files.single.value.length, 3);
      }
      handler.resolve(Response(requestOptions: request, data: {'status': true}));
    }));
    final repository = RemoteTimeSlotRecordsRepository(dio);
    await repository.updateRecord(loginUserId: '14', fileNoteId: '28', note: 'Updated note', type: 'Note');
    await repository.updateRecord(loginUserId: '14', fileNoteId: '28', note: '', type: 'File', filePath: file.path, fileName: 'original.pdf');
    expect(calls, 2);
  });
}
