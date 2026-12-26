import '../../domain/entities/get_event_category_entity.dart';
import '../../domain/entities/submit_event_category_entity.dart';
import '../../domain/entities/submit_event_data_entity.dart';

import '../../domain/repository/project_event_repository.dart';
import '../datasource/project_event_remote_datasource.dart';

class ProjectEventRepositoryImpl implements ProjectEventRepository {
  final ProjectEventRemoteDatasource remoteDatasource;

  ProjectEventRepositoryImpl(this.remoteDatasource);

  @override
  Future<SubmitEventCategoryEntity> submitEventCategory({
    required String loginUserId,
    required String projectId,
    required String eventCategoryName,
  }) {
    return remoteDatasource.submitEventCategory(
      loginUserId: loginUserId,
      projectId: projectId,
      eventCategoryName: eventCategoryName,
    );
  }

  @override
  Future<GetEventCategoryEntity> getEventCategory({
    required String loginUserId,
    required String projectId,
  }) {
    return remoteDatasource.getEventCategory(
      loginUserId: loginUserId,
      projectId: projectId,
    );
  }

  @override
  Future<SubmitEventDataEntity> submitEventData({
    required String loginUserId,
    required String projectId,
    required List<EventDataItem> eventData,
  }) {
    return remoteDatasource.submitEventData(
      loginUserId: loginUserId,
      projectId: projectId,
      eventData: eventData,
    );
  }

  @override
  Future<void> deleteProjectEvent({
    required String loginUserId,
    required String eventId,
  }) {
    return remoteDatasource.deleteProjectEvent(
      loginUserId: loginUserId,
      eventId: eventId,
    );
  }

  @override
  Future<void> updateProjectEvent({
    required String loginUserId,
    required String eventId,
    required String eventName,
  }) {
    return remoteDatasource.updateProjectEvent(
      loginUserId: loginUserId,
      eventId: eventId,
      eventName: eventName,
    );
  }
}
