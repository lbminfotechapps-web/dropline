import '../../domain/entities/event_area.dart';
import '../../domain/entities/event_category.dart';
import '../../domain/entities/event_choice.dart';
import '../../domain/repositories/event_options_repository.dart';
import '../datasources/category_events_remote_datasource.dart';
import '../datasources/project_area_remote_datasource.dart';

class EventOptionsRepositoryImpl implements EventOptionsRepository {
  const EventOptionsRepositoryImpl(this._areas, this._events);

  final ProjectAreaRemoteDataSource _areas;
  final CategoryEventsRemoteDataSource _events;

  @override
  Future<List<EventArea>> getAreas(String userId, String projectId) =>
      _areas.getProjectAreas(userId: userId, projectId: projectId);

  @override
  Future<List<EventCategory>> getCategories(String userId, String projectId) =>
      _events.getCategories(userId: userId, projectId: projectId);

  @override
  Future<List<EventChoice>> getEvents(
    String userId,
    String projectId,
    String categoryId,
  ) => _events.getEvents(
    userId: userId,
    projectId: projectId,
    categoryId: categoryId,
  );
}
