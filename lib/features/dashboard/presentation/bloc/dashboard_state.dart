import 'package:dropline/features/dashboard/domain/entity/inpunch_entity.dart';
import 'package:dropline/features/dashboard/domain/entity/notification_entity.dart';
import 'package:dropline/features/dashboard/domain/entity/project_entity.dart';
import 'package:equatable/equatable.dart';
enum DashboardStatus {
  initial,
  loading,
  success,
  failure,
}

class DashboardState extends Equatable {
  final DashboardStatus dashboardStatus;
  final DashboardStatus punchInStatus;
  final DashboardStatus notificationStatus;

  final String errorMessage;
  final String notificationErrorMessage;

  final List<ProjectEntity> projectList;

  final InPunchEntity? inPunchData;

  final NotificationResponseEntity?
      notificationResponseEntity;

  const DashboardState({
    this.dashboardStatus = DashboardStatus.initial,
    this.punchInStatus = DashboardStatus.initial,
    this.notificationStatus = DashboardStatus.initial,
    this.errorMessage = '',
    this.notificationErrorMessage = '',
    this.projectList = const [],
    this.inPunchData,
    this.notificationResponseEntity,
  });

  DashboardState copyWith({
    DashboardStatus? dashboardStatus,
    DashboardStatus? punchInStatus,
    DashboardStatus? notificationStatus,
    String? errorMessage,
    String? notificationErrorMessage,
    List<ProjectEntity>? projectList,
    InPunchEntity? inPunchData,
    NotificationResponseEntity? notificationResponseEntity,
  }) {
    return DashboardState(
      dashboardStatus:
          dashboardStatus ?? this.dashboardStatus,

      punchInStatus:
          punchInStatus ?? this.punchInStatus,

      notificationStatus:
          notificationStatus ?? this.notificationStatus,

      errorMessage:
          errorMessage ?? this.errorMessage,

      notificationErrorMessage:
          notificationErrorMessage ??
              this.notificationErrorMessage,

      projectList:
          projectList ?? this.projectList,

      inPunchData:
          inPunchData ?? this.inPunchData,

      notificationResponseEntity:
          notificationResponseEntity ??
              this.notificationResponseEntity,
    );
  }

  @override
  List<Object?> get props => [
        dashboardStatus,
        punchInStatus,
        notificationStatus,
        errorMessage,
        notificationErrorMessage,
        projectList,
        inPunchData,
        notificationResponseEntity,
      ];
}