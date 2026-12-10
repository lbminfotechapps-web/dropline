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
  FetchProjectsEvent(this.userId, {this.completion});
}
