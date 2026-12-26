import '../entities/get_event_category_entity.dart';
import '../entities/submit_event_category_entity.dart';
import '../entities/submit_event_data_entity.dart';

abstract class ProjectEventRepository {
  Future<SubmitEventCategoryEntity> submitEventCategory({
    required String loginUserId,
    required String projectId,
    required String eventCategoryName,
  });

  Future<GetEventCategoryEntity> getEventCategory({
    required String loginUserId,
    required String projectId,
  });

  Future<SubmitEventDataEntity> submitEventData({
    required String loginUserId,
    required String projectId,
    required List<EventDataItem> eventData,
  });

  Future<void> deleteProjectEvent({
    required String loginUserId,
    required String eventId,
  });

  Future<void> updateProjectEvent({
    required String loginUserId,
    required String eventId,
    required String eventName,
  });
}
