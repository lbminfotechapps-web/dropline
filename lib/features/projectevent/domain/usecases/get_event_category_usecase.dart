import '../entities/get_event_category_entity.dart';
import '../repository/project_event_repository.dart';

class GetEventCategoryUsecase {
  final ProjectEventRepository repository;

  GetEventCategoryUsecase(this.repository);

  Future<GetEventCategoryEntity> call({
    required String loginUserId,
    required String projectId,
  }) {
    return repository.getEventCategory(
      loginUserId: loginUserId,
      projectId: projectId,
    );
  }
}