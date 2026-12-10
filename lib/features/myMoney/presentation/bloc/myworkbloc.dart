import 'dart:async';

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
