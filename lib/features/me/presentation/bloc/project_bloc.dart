import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_projects_usecase.dart';
import 'project_event.dart';
import 'project_state.dart';

class ProjectBloc extends Bloc<ProjectEvent, ProjectState> {
  final GetProjectsUseCase getProjectsUseCase;

  ProjectBloc(this.getProjectsUseCase) : super(ProjectInitial()) {
    on<FetchProjectsEvent>(_onFetchProjects);
    on<FetchProjectAccess>(_onFetchProjectAccess);
  }

  Future<void> _onFetchProjects(
    FetchProjectsEvent event,
    Emitter<ProjectState> emit,
  ) async {
    emit(ProjectLoading());

    try {
      final projects = await getProjectsUseCase(event.userId);

      emit(ProjectLoaded(projects));
    } catch (e) {
      emit(ProjectError(displayErrorMessage(e)));
    } finally {
      event.completion?.complete();
    }
  }

  FutureOr<void> _onFetchProjectAccess(
    FetchProjectAccess event,
    Emitter<ProjectState> emit,
  ) async {
    emit(ProjectAccessLoading());

    try {
      final projectsAccess = await getProjectsUseCase.getUserProjectAccess(
        event.userId,
        event.projectId,
      );

      emit(ProjectAccessLoaded(projectsAccess));
    } catch (e) {
      emit(ProjectAccesssError(displayErrorMessage(e)));
    }
  }
}
