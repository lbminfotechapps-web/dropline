import 'package:dropline/features/me/domain/entities/role_task_entity.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/project_entity.dart';

abstract class ProjectState extends Equatable {
  const ProjectState();

  @override
  List<Object?> get props => [];
}

class ProjectInitial extends ProjectState {}

class ProjectLoading extends ProjectState {}

class ProjectLoaded extends ProjectState {
  final List<ProjectEntity> projects;

  const ProjectLoaded(this.projects);

  @override
  List<Object?> get props => [projects];
}

class ProjectError extends ProjectState {
  final String message;

  const ProjectError(this.message);

  @override
  List<Object?> get props => [message];
}

class ProjectAccesInitial extends ProjectState {}

class ProjectAccessLoading extends ProjectState {}

class ProjectAccessLoaded extends ProjectState {
  final RoleTaskResponseEntity? projectAccess;

  const ProjectAccessLoaded(this.projectAccess);

  @override
  List<Object?> get props => [projectAccess];
}

class ProjectAccesssError extends ProjectState {
  final String message;

  const ProjectAccesssError(this.message);

  @override
  List<Object?> get props => [message];
}
