

import 'package:dropline/features/projectevent/domain/entities/get_event_category_entity.dart';
import 'package:dropline/features/projectevent/domain/entities/submit_event_category_entity.dart';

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
}