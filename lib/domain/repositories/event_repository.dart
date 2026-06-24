import '../../models/event.dart';

abstract interface class EventRepository {
  Future<List<Event>> getAll();

  Future<Event> create(Event event, {List<int> tagIds = const []});

  Future<void> update(Event event, {List<int> tagIds = const []});

  Future<List<int>> getTagIds(int eventId);

  // tag ids per event id; events with no tags are absent
  Future<Map<int, Set<int>>> allTagLinks();

  Future<void> setDeleted(int id, bool isDeleted);

  // also removes the event's tag links and comments
  Future<void> delete(int id);
}
