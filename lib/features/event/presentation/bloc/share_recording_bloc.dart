import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/event/domain/usecases/share_recording_usecases.dart';
import 'package:dropline/features/event/presentation/bloc/share_recording_event.dart';
import 'package:dropline/features/event/presentation/bloc/share_recording_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ShareRecordingBloc
    extends Bloc<ShareRecordingEvent, ShareRecordingState> {
  final ShareRecordingUsecases shareRecordingUsecases;

  ShareRecordingBloc({required this.shareRecordingUsecases})
    : super(const ShareRecordingState()) {
    on<ShareRecordingDataEvent>(_onShareRecordData);
    on<SendReceivedRecordsEvent>(_onGetSendReceivedRecord);
  }

  Future<void> _onShareRecordData(
    ShareRecordingDataEvent event,
    Emitter<ShareRecordingState> emit,
  ) async {
    emit(state.copyWith(status: ShareRecordingStatus.loading));

    try {
      await shareRecordingUsecases.shareRecordingData(event.jsonData);

      emit(state.copyWith(status: ShareRecordingStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: ShareRecordingStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onGetSendReceivedRecord(
    SendReceivedRecordsEvent event,
    Emitter<ShareRecordingState> emit,
  ) async {
    emit(state.copyWith(status: ShareRecordingStatus.loading));

    try {
      final data = await shareRecordingUsecases.getSentReceivedRecordList(
        event.userId,
        event.sentUserId,
        event.type,
      );

      emit(
        state.copyWith(
          status: ShareRecordingStatus.success,
          sharedFilesResponseEntity: data,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ShareRecordingStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}
