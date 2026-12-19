import 'dart:async';

import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';
import 'package:dropline/features/myMoney/domain/usecase/myworkmoneyusecase.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

class Myworkbloc extends Bloc<Myworkevent, Myworkstate> {
  final Myworkmoneyusecase myworkmoneyusecase;
  int _shiftRequest = 0;

  Myworkbloc({required this.myworkmoneyusecase}) : super(const Myworkstate()) {
    on<StoreMyWorkEvent>(_onStoreMyWork);
    on<GetShiftEvent>(_onGetShift);
    on<GetAllProjectShiftsEvent>(_onGetAllProjectShifts);
  }

  Future<void> _onGetAllProjectShifts(
    GetAllProjectShiftsEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    final request = ++_shiftRequest;
    emit(const Myworkstate(status: Myworkstatus.loading));
    try {
      final responses = await Future.wait(event.projectIds.map(
        (id) => myworkmoneyusecase.getShiftDetails(
          event.userId, id, '', event.fromDate, event.toDate,
        ),
      ));
      if (request != _shiftRequest || emit.isDone) return;
      for (final response in responses) {
        if (!response.status) throw Exception(response.message);
      }
      final results = responses.map((response) => response.result).whereType<ShiftResultEntity>();
      final result = ShiftResultEntity(
        projectId: '', userId: event.userId,
        totalShiftMasters: results.fold(0, (sum, item) => sum + item.totalShiftMasters),
        shiftMasters: results.expand((item) => item.shiftMasters).toList(),
        totalRate: results.fold(0.0, (sum, item) => sum + item.totalRate),
        totalHrs: results.fold(0.0, (sum, item) => sum + item.totalHrs),
      );
      emit(state.copyWith(status: Myworkstatus.success,
        shiftDetailsResponseEntity: ShiftDetailsResponseEntity(status: true, message: '', result: result), errorMessage: ''));
    } catch (e) {
      if (request != _shiftRequest || emit.isDone) return;
      emit(state.copyWith(status: Myworkstatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> _onStoreMyWork(
    StoreMyWorkEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    emit(state.copyWith(status: Myworkstatus.loading));

    try {
      await myworkmoneyusecase.storeShiftData(event.jsonData);

      emit(state.copyWith(status: Myworkstatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Myworkstatus.failure,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  FutureOr<void> _onGetShift(
    GetShiftEvent event,
    Emitter<Myworkstate> emit,
  ) async {
    final request = ++_shiftRequest;
    try {
      emit(const Myworkstate(status: Myworkstatus.loading));

      final response = await myworkmoneyusecase.getShiftDetails(
        event.userId,
        event.projectId,
        event.type,
        event.fromDate,
        event.toDate,
      );
      if (request != _shiftRequest || emit.isDone) return;
      if (!response.status) throw Exception(response.message);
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
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
