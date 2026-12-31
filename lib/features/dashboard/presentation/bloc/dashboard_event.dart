import 'package:equatable/equatable.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

// class GetProjectList extends DashboardEvent {
//   const GetProjectList();
// }

class PunchInEvent extends DashboardEvent {
  final String loginUserId;
  final String projectName;
  final String projectId;
  final String type;
  final String id;
  final String inOutTime;

  const PunchInEvent({
    required this.loginUserId,
    required this.projectName,
    required this.projectId,
    required this.type,
    required this.id,
    required this.inOutTime,
  });

  @override
  List<Object?> get props => [
    loginUserId,
    projectName,
    projectId,
    type,
    id,
    inOutTime,
  ];
}

class NotificationEvent extends DashboardEvent {
  final String loginUserId;

  const NotificationEvent({required this.loginUserId});

  @override
  List<Object?> get props => [loginUserId];
}

class NotificationFlushEvent extends DashboardEvent {
  final String loginUserId;

  const NotificationFlushEvent({required this.loginUserId});

  @override
  List<Object?> get props => [loginUserId];
}
