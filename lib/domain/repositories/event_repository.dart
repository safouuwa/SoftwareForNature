import '../../models/event.dart';

abstract interface class EventRepository {
  Future<List<Event>> getAll();

  /// Inserts [event] (its id is ignored) and links [tagIds];
  /// returns the event with its assigned id.
  Future<Event> create(Event event, {List<int> tagIds = const []});

  /// Removes the event with [id] along with its tag links and comments.
  Future<void> delete(int id);
}
