import 'package:dropline/features/event/data/datasources/record_share_datasource.dart';
import 'package:dropline/features/event/domain/entities/shared_files_entity.dart';
import 'package:dropline/features/event/domain/repositories/share_record_repo.dart';

class ShareRecordRepoImp implements ShareRecordRepo {
  final RecordShareDatasource recordShareDatasource;

  ShareRecordRepoImp(this.recordShareDatasource);

  @override
  Future<void> shareRecordingData(Map<String, dynamic> jsonData) {
    return recordShareDatasource.shareRecordData(jsonData);
  }

  @override
  Future<SharedFilesResponseEntity> getSentReceivedRecordList(
    String userId,
    String sentUserId,
    String type,
  ) {
    return recordShareDatasource.getSentReceivedRecordList(
      userId,
      sentUserId,
      type,
    );
  }
}
