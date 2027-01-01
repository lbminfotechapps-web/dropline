import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';
import 'package:dropline/features/myMoney/domain/usecase/myworkmoneyusecase.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
class Myworkbloc extends Bloc<Myworkevent, Myworkstate> {
  final Myworkmoneyusecase myworkmoneyusecase;

  int _shiftRequest = 0;

  Myworkbloc({
    required this.myworkmoneyusecase,
  }) : super(const Myworkstate()) {
    on<StoreMyWorkEvent>(_onStoreMyWork);
    on<GetShiftEvent>(_onGetShift);
    on<GetAllProjectShiftsEvent>(_onGetAllProjectShifts);
  }

  /// Fetch shift details for all selected projects.
  Future<void> _onGetAllProjectShifts(
    GetAllProjectShiftsEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    final request = ++_shiftRequest;

    emit(
      const Myworkstate(
        status: Myworkstatus.loading,
      ),
    );

    try {
      final responses = await Future.wait(
        event.projectIds.map(
          (projectId) => myworkmoneyusecase.getShiftDetails(
            event.userId,
            projectId,
            '',
            event.fromDate,
            event.toDate,
          ),
        ),
      );

      // Ignore this result if a newer shift request has started.
      if (request != _shiftRequest || emit.isDone) return;

      for (final response in responses) {
        if (!response.status) {
          throw Exception(response.message);
        }
      }

      // Each response.result is already a List<ShiftResultEntity>.
      // Combine the punch records from all projects into one list.
      final List<ShiftResultEntity> allResults = responses
          .expand((response) => response.result)
          .toList();

      final combinedResponse = ShiftDetailsResponseEntity(
        status: true,
        message: 'Shift details fetched successfully.',
        result: allResults,
      );

      emit(
        state.copyWith(
          status: Myworkstatus.success,
          shiftDetailsResponseEntity: combinedResponse,
          errorMessage: '',
        ),
      );
    } catch (e) {
      if (request != _shiftRequest || emit.isDone) return;

      emit(
        state.copyWith(
          status: Myworkstatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  /// Save shift data.
  Future<void> _onStoreMyWork(
    StoreMyWorkEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    emit(
      state.copyWith(
        status: Myworkstatus.loading,
      ),
    );

    try {
      await myworkmoneyusecase.storeShiftData(event.jsonData);

      emit(
        state.copyWith(
          status: Myworkstatus.success,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: Myworkstatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  /// Fetch shift details for one project.
  Future<void> _onGetShift(
    GetShiftEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    final request = ++_shiftRequest;

    emit(
      const Myworkstate(
        status: Myworkstatus.loading,
      ),
    );

    try {
      final response = await myworkmoneyusecase.getShiftDetails(
        event.userId,
        event.projectId,
        event.type,
        event.fromDate,
        event.toDate,
      );

      // Ignore this result if a newer shift request has started.
      if (request != _shiftRequest || emit.isDone) return;

      if (!response.status) {
        throw Exception(response.message);
      }

      emit(
        state.copyWith(
          status: Myworkstatus.success,
          shiftDetailsResponseEntity: response,
          errorMessage: '',
        ),
      );
    } catch (e) {
      if (request != _shiftRequest || emit.isDone) return;

      emit(
        state.copyWith(
          status: Myworkstatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}