import '../entities/event_area.dart';
import '../entities/event_category.dart';
import '../entities/event_choice.dart';
import '../repositories/event_options_repository.dart';

class LoadEventOptions {
  const LoadEventOptions(this._repository);

  final EventOptionsRepository _repository;

  Future<List<EventArea>> areas(String userId, String projectId) =>
      _repository.getAreas(userId, projectId);

  Future<List<EventCategory>> categories(String userId, String projectId) =>
      _repository.getCategories(userId, projectId);

  Future<List<EventChoice>> events(
    String userId,
    String projectId,
    String categoryId,
  ) => _repository.getEvents(userId, projectId, categoryId);
}
