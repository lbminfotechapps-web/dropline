import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_event_category_usecase.dart';
import '../../domain/usecases/submit_event_category_usecase.dart';
import '../../domain/usecases/submit_event_data_usecase.dart';
import '../../domain/entities/get_event_category_entity.dart';

import 'project_event_event.dart';
import 'project_event_state.dart';

class ProjectEventBloc
    extends Bloc<ProjectEventEvent, ProjectEventState> {
  final SubmitEventCategoryUsecase submitEventCategoryUsecase;
  final GetEventCategoryUsecase getEventCategoryUsecase;
  final SubmitEventDataUsecase submitEventDataUsecase;

  ProjectEventBloc({
    required this.submitEventCategoryUsecase,
    required this.getEventCategoryUsecase,
    required this.submitEventDataUsecase,
  }) : super(ProjectEventInitial()) {
    on<SubmitEventCategoryEvent>(_submitEventCategory);
    on<GetEventCategoryEvent>(_getEventCategory);
    on<SubmitEventDataEvent>(_submitEventData);
  }

  bool get _busy =>
      state is SubmitEventCategoryLoading ||
      state is GetEventCategoryLoading ||
      state is SubmitEventDataLoading;

  bool _isEmptyCategoryMessage(String message) {
    final text = message.toLowerCase().trim();
    return RegExp(r'\bno\s+(event\s+)?categor(?:y|ies)\b').hasMatch(text) ||
        RegExp(r'\bno\s+(?:data|records?)\s+found\b').hasMatch(text);
  }

  void _emitEmptyCategories(Emitter<ProjectEventState> emit) {
    emit(const GetEventCategorySuccess(GetEventCategoryEntity(
      status: true,
      message: '',
      result: [],
    )));
  }

  // ==========================================
  // SUBMIT EVENT CATEGORY
  // ==========================================

  Future<void> _submitEventCategory(
    SubmitEventCategoryEvent event,
    Emitter<ProjectEventState> emit,
  ) async {
    if (_busy) return;

    emit(SubmitEventCategoryLoading());

    try {
      final result = await submitEventCategoryUsecase(
        loginUserId: event.loginUserId,
        projectId: event.projectId,
        eventCategoryName: event.eventCategoryName,
      );

      if (result.status) {
        emit(
          SubmitEventCategorySuccess(
            response: result,
            categoryName: event.eventCategoryName,
          ),
        );
      } else {
        emit(
          SubmitEventCategoryError(
            result.message.isEmpty
                ? 'Unable to add category'
                : result.message,
          ),
        );
      }
    } catch (e) {
      emit(
        SubmitEventCategoryError(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  // ==========================================
  // GET EVENT CATEGORY
  // ==========================================

  Future<void> _getEventCategory(
    GetEventCategoryEvent event,
    Emitter<ProjectEventState> emit,
  ) async {
    if (_busy) return;

    emit(GetEventCategoryLoading());

    try {
      final result = await getEventCategoryUsecase(
        loginUserId: event.loginUserId,
        projectId: event.projectId,
      );

      if (result.status) {
        emit(GetEventCategorySuccess(result));
      } else if (_isEmptyCategoryMessage(result.message)) {
        _emitEmptyCategories(emit);
      } else {
        emit(
          GetEventCategoryError(
            result.message.isEmpty
                ? 'Unable to load categories'
                : result.message,
          ),
        );
      }
    } catch (e) {
      if (_isEmptyCategoryMessage(e.toString())) {
        _emitEmptyCategories(emit);
        return;
      }
      emit(
        GetEventCategoryError(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  // ==========================================
  // SUBMIT EVENT DATA
  // ==========================================

  Future<void> _submitEventData(
    SubmitEventDataEvent event,
    Emitter<ProjectEventState> emit,
  ) async {
    if (_busy) return;

    emit(SubmitEventDataLoading());

    try {
      if (event.loginUserId.trim().isEmpty ||
          event.projectId.trim().isEmpty ||
          event.eventData.isEmpty ||
          event.eventData.any(
            (e) =>
                e.eventCategoryId.trim().isEmpty ||
                e.eventName.trim().isEmpty,
          )) {
        emit(
          const SubmitEventDataError(
            'Invalid event data',
          ),
        );
        return;
      }

      final result = await submitEventDataUsecase(
        loginUserId: event.loginUserId,
        projectId: event.projectId,
        eventData: event.eventData,
      );

      if (result.status) {
        emit(SubmitEventDataSuccess(result));
      } else {
        emit(
          SubmitEventDataError(
            result.message.isEmpty
                ? 'Unable to submit events'
                : result.message,
          ),
        );
      }
    } catch (e) {
      emit(
        SubmitEventDataError(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
