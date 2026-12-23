import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/areas/domain/usecase/areausecase.dart';
import 'package:dropline/features/areas/presentation/bloc/areaevent.dart';
import 'package:dropline/features/areas/presentation/bloc/areastate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';



class Areabloc extends Bloc<Areaevent, Areastate> {
  final Areausecase areausecase;

  Areabloc({
    required this.areausecase,
  }) : super(const Areastate()) {
    on<StoreAreaEvent>(_onStoreArea);
  }

  Future<void> _onStoreArea(
    StoreAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(
      state.copyWith(
        status: Areastatus.loading,
      ),
    );

    try {
      await areausecase.storeAreaData(event.jsonData);

      emit(
        state.copyWith(
          status: Areastatus.success,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}