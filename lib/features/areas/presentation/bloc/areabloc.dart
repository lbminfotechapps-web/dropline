import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/areas/domain/usecase/areausecase.dart';
import 'package:dropline/features/areas/presentation/bloc/areaevent.dart';
import 'package:dropline/features/areas/presentation/bloc/areastate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Areabloc extends Bloc<Areaevent, Areastate> {
  final Areausecase areausecase;

  Areabloc({required this.areausecase}) : super(const Areastate()) {
    on<StoreAreaEvent>(_onStoreArea);
    on<UpdateMainAreaEvent>(_onUpdateMainArea);
    on<UpdateSubAreaEvent>(_onUpdateSubArea);

    on<UpdateSmallerAreaEvent>(_onUpdateSmallerArea);
    on<UpdateSmallestAreaEvent>(_onUpdateSmallestArea);

    on<DeleteMainAreaEvent>(_onDeleteMainArea);
    on<DeleteSubAreaEvent>(_onDeleteSubArea);

    on<DeleteSmallerAreaEvent>(_onDeleteSmallerArea);
    on<DeleteSmallestAreaEvent>(_onDeleteSmallestArea);
  }

  Future<void> _onStoreArea(
    StoreAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));

    try {
      await areausecase.storeAreaData(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onUpdateMainArea(
    UpdateMainAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));

    try {
      await areausecase.updateMainArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onUpdateSubArea(
    UpdateSubAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.updateSubArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onUpdateSmallerArea(
    UpdateSmallerAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.updateSmallerArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onUpdateSmallestArea(
    UpdateSmallestAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.updateSmallesttArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onDeleteMainArea(
    DeleteMainAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.deleteMainArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onDeleteSubArea(
    DeleteSubAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.deleteSubArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onDeleteSmallerArea(
    DeleteSmallerAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.deleteSmallerArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: Areastatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onDeleteSmallestArea(
    DeleteSmallestAreaEvent event,
    Emitter<Areastate> emit,
  ) async {
    emit(state.copyWith(status: Areastatus.loading));
    try {
      await areausecase.deleteSmallesttArea(event.jsonData);

      emit(state.copyWith(status: Areastatus.success));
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
