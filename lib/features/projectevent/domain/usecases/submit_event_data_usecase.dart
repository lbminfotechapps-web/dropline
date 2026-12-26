import '../entities/submit_event_data_entity.dart';
import '../repository/project_event_repository.dart';

class SubmitEventDataUsecase {
  final ProjectEventRepository repository;

  SubmitEventDataUsecase(this.repository);

  Future<SubmitEventDataEntity> call({
    required String loginUserId,
    required String projectId,
    required List<EventDataItem> eventData,
  }) {
    return repository.submitEventData(
      loginUserId: loginUserId,
      projectId: projectId,
      eventData: eventData,
    );
  }

  Future<void> deleteProjectEvent({
    required String loginUserId,
    required String eventId,
  }) {
    return repository.deleteProjectEvent(
      loginUserId: loginUserId,
      eventId: eventId,
    );
  }

  Future<void> updateProjectEvent({
    required String loginUserId,
    required String eventId,
    required String eventName,
  }) {
    return repository.updateProjectEvent(
      loginUserId: loginUserId,
      eventId: eventId,
      eventName: eventName,
    );
  }
}
