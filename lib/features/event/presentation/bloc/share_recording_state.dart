import 'package:dropline/features/event/domain/entities/shared_files_entity.dart';
import 'package:equatable/equatable.dart';

enum ShareRecordingStatus { initial, loading, success, failure }

class ShareRecordingState extends Equatable {
  final ShareRecordingStatus status;
  final String? errorMessage;

  final SharedFilesResponseEntity? sharedFilesResponseEntity;

  const ShareRecordingState({
    this.status = ShareRecordingStatus.initial,
    this.errorMessage,
    this.sharedFilesResponseEntity,
  });

  ShareRecordingState copyWith({
    ShareRecordingStatus? status,
    String? errorMessage,
    SharedFilesResponseEntity? sharedFilesResponseEntity,
  }) {
    return ShareRecordingState(
      status: status ?? this.status,
      errorMessage: errorMessage,
      sharedFilesResponseEntity:
          sharedFilesResponseEntity ?? this.sharedFilesResponseEntity,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, sharedFilesResponseEntity];
}
