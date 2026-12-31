import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/dashboard/domain/usecase/dashboard_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dashboard_event.dart';
import 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final DashboardUsecase dashboardUsecase;

  DashboardBloc(this.dashboardUsecase) : super(const DashboardState()) {
    // on<GetProjectList>(_onGetProjectList);
    on<PunchInEvent>(_onPunchIn);
    on<NotificationEvent>(_onGetNotifications);
    on<NotificationFlushEvent>(_onNotificationFlush);
  }

  Future<void> _onPunchIn(
    PunchInEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.punchInStatus == DashboardStatus.loading) return;
    emit(
      state.copyWith(punchInStatus: DashboardStatus.loading, errorMessage: ''),
    );

    try {
      final response = await dashboardUsecase.punchIn(
        event.loginUserId,
        event.projectName,
        event.projectId,
        event.type,
        event.id,
        event.inOutTime,
      );

      if (response.status &&
          (event.type == 'Outpunch' || response.result.isNotEmpty)) {
        emit(
          state.copyWith(
            punchInStatus: DashboardStatus.success,
            errorMessage: response.message,
            inPunchData: response.result.isEmpty ? null : response.result.first,
          ),
        );

        debugPrint('Punch In Success: ${response.message}');
      } else {
        emit(
          state.copyWith(
            punchInStatus: DashboardStatus.failure,
            errorMessage: response.message.isNotEmpty
                ? response.message
                : event.type == 'Outpunch'
                ? 'Punch out failed'
                : 'Punch In failed',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          punchInStatus: DashboardStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onGetNotifications(
    NotificationEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(
      state.copyWith(
        notificationStatus: DashboardStatus.loading,
        notificationErrorMessage: '',
      ),
    );

    try {
      final notifications = await dashboardUsecase.getNotification(
        event.loginUserId,
      );

      emit(
        state.copyWith(
          notificationStatus: DashboardStatus.success,
          notificationResponseEntity: notifications,
          notificationErrorMessage: '',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          notificationStatus: DashboardStatus.failure,
          notificationErrorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onNotificationFlush(
    NotificationFlushEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(dashboardStatus: DashboardStatus.loading));

    try {
      await dashboardUsecase.flushNotifications(event.loginUserId);

      emit(state.copyWith(dashboardStatus: DashboardStatus.success));
      add(NotificationEvent(loginUserId: event.loginUserId));
    } catch (e) {
      emit(
        state.copyWith(
          dashboardStatus: DashboardStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}
