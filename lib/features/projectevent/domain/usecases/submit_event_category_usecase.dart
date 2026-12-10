import '../entities/submit_event_category_entity.dart';
import '../repository/project_event_repository.dart';

class SubmitEventCategoryUsecase {
  final ProjectEventRepository repository;

  SubmitEventCategoryUsecase(this.repository);

  Future<SubmitEventCategoryEntity> call({
    required String loginUserId,
    required String projectId,
    required String eventCategoryName,
  }) {
    return repository.submitEventCategory(
      loginUserId: loginUserId,
      projectId: projectId,
      eventCategoryName: eventCategoryName,
    );
  }
}