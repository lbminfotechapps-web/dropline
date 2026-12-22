import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class ProjectEvent extends Equatable {
  const ProjectEvent();

  @override
  List<Object?> get props => [];
}

class FetchProjectsEvent extends ProjectEvent {
  final String userId;
  final Completer<void>? completion;
const  FetchProjectsEvent(this.userId, {this.completion});
}

class FetchProjectAccess extends ProjectEvent {
  final String userId;
  final String projectId;
  const FetchProjectAccess(this.userId, this.projectId);
}
