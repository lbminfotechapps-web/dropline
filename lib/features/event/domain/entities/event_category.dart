import 'event_choice.dart';

class EventCategory {
  EventCategory(this.id, this.name, List<EventChoice> events)
    : events = List.unmodifiable(events);

  final String id;
  final String name;
  final List<EventChoice> events;
}
