import '../../models/event.dart';

abstract interface class EventRepository {
  Future<List<Event>> getAll();

  /// Inserts [event] (its id is ignored) and links [tagIds];
  /// returns the event with its assigned id.
  Future<Event> create(Event event, {List<int> tagIds = const []});

  /// Updates [event] in place and replaces its tag links with [tagIds].
  Future<void> update(Event event, {List<int> tagIds = const []});

  /// Tag ids currently linked to [eventId].
  Future<List<int>> getTagIds(int eventId);

  /// Tag ids linked to every event, keyed by event id. Events with no tags are
  /// absent. Used to filter the whole event set without a per-event lookup.
  Future<Map<int, Set<int>>> allTagLinks();

  /// Sets the soft-delete flag on the event with [id].
  Future<void> setDeleted(int id, bool isDeleted);

  /// Removes the event with [id] along with its tag links and comments.
  Future<void> delete(int id);
}
