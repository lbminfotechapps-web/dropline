import '../../domain/entities/get_event_category_entity.dart';
import '../../domain/entities/submit_event_category_entity.dart';
import '../../domain/entities/submit_event_data_entity.dart';

abstract class ProjectEventState {
  const ProjectEventState();
}

class ProjectEventInitial extends ProjectEventState {}

// ==========================================
// SUBMIT EVENT CATEGORY STATES
// ==========================================

class SubmitEventCategoryLoading extends ProjectEventState {}

class SubmitEventCategorySuccess extends ProjectEventState {
  final SubmitEventCategoryEntity response;
  final String categoryName;

  const SubmitEventCategorySuccess({
    required this.response,
    required this.categoryName,
  });
}

class SubmitEventCategoryError extends ProjectEventState {
  final String message;

  const SubmitEventCategoryError(this.message);
}

// ==========================================
// GET EVENT CATEGORY STATES
// ==========================================

class GetEventCategoryLoading extends ProjectEventState {}

class GetEventCategorySuccess extends ProjectEventState {
  final GetEventCategoryEntity response;

  const GetEventCategorySuccess(this.response);
}

class GetEventCategoryError extends ProjectEventState {
  final String message;

  const GetEventCategoryError(this.message);
}

// ==========================================
// SUBMIT EVENT DATA STATES
// ==========================================

class SubmitEventDataLoading extends ProjectEventState {}

class SubmitEventDataSuccess extends ProjectEventState {
  final SubmitEventDataEntity response;

  const SubmitEventDataSuccess(this.response);
}

class SubmitEventDataError extends ProjectEventState {
  final String message;

  const SubmitEventDataError(this.message);
}

// ==========================================
// UPDATE PROJECT EVENT STATES
// ==========================================

class UpdateProjectEventLoading extends ProjectEventState {}

class UpdateProjectEventSuccess extends ProjectEventState {
  final String eventId;

  const UpdateProjectEventSuccess({required this.eventId});
}

class UpdateProjectEventError extends ProjectEventState {
  final String message;

  const UpdateProjectEventError(this.message);
}

// ==========================================
// DELETE PROJECT EVENT STATES
// ==========================================

class DeleteProjectEventLoading extends ProjectEventState {}

class DeleteProjectEventSuccess extends ProjectEventState {
  final String eventId;

  const DeleteProjectEventSuccess({required this.eventId});
}

class DeleteProjectEventError extends ProjectEventState {
  final String message;

  const DeleteProjectEventError(this.message);
}
