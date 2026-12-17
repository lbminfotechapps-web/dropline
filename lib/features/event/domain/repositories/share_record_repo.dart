import 'package:dropline/features/event/domain/entities/shared_files_entity.dart';

abstract class ShareRecordRepo {
  Future<void> shareRecordingData(Map<String, dynamic> jsonData);

  Future<SharedFilesResponseEntity> getSentReceivedRecordList(
    String userId,
    String sentUserId,
    String type,
  );
}
