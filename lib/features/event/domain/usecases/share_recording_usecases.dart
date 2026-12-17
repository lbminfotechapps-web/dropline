import 'package:dropline/features/event/domain/entities/shared_files_entity.dart';
import 'package:dropline/features/event/domain/repositories/share_record_repo.dart';

class ShareRecordingUsecases {
  final ShareRecordRepo shareRecordRepo;

  ShareRecordingUsecases({required this.shareRecordRepo});

  Future<void> shareRecordingData(Map<String, dynamic> jsonData) async {
    return await shareRecordRepo.shareRecordingData(jsonData);
  }

  Future<SharedFilesResponseEntity> getSentReceivedRecordList(
    String userId,
    String sentUserId,
    String type,
  ) {
    return shareRecordRepo.getSentReceivedRecordList(userId, sentUserId, type);
  }
}
