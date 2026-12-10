import '../entities/event_area.dart';
import '../entities/event_category.dart';
import '../entities/event_choice.dart';

abstract interface class EventOptionsRepository {
  Future<List<EventArea>> getAreas(String userId, String projectId);
  Future<List<EventCategory>> getCategories(String userId, String projectId);
  Future<List<EventChoice>> getEvents(
    String userId,
    String projectId,
    String categoryId,
  );
}
