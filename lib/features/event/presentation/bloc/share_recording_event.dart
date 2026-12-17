import 'package:equatable/equatable.dart';

abstract class ShareRecordingEvent extends Equatable {
  const ShareRecordingEvent();

  @override
  List<Object?> get props => [];
}

class ShareRecordingDataEvent extends ShareRecordingEvent {
  final Map<String, dynamic> jsonData;

  const ShareRecordingDataEvent({required this.jsonData});

  @override
  List<Object?> get props => [jsonData];
}

class SendReceivedRecordsEvent extends ShareRecordingEvent {
  final String userId;
  final String sentUserId;
  final String type;

  const SendReceivedRecordsEvent({
    required this.userId,
    required this.sentUserId,
    required this.type,
  });

  @override
  List<Object?> get props => [userId, sentUserId, type];
}
