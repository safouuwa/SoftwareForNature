import 'package:sqflite/sqflite.dart';

import '../../domain/repositories/event_repository.dart';
import '../../models/event.dart';
import '../database_helper.dart';

class EventRepositoryImpl implements EventRepository {
  @override
  Future<List<Event>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('events', orderBy: 'startdate');
    return rows.map(Event.fromMap).toList();
  }

  @override
  Future<Event> create(Event event, {List<int> tagIds = const []}) async {
    final db = await DatabaseHelper.instance.database;
    final id = await db.insert('events', event.toMap());
    await _setTags(db, id, tagIds);
    return event.copyWith(id: id);
  }

  Future<void> _setTags(Database db, int eventId, List<int> tagIds) async {
    if (tagIds.isEmpty) return;
    final batch = db.batch();
    for (final tagId in tagIds) {
      batch.insert('event_tags', {'event_id': eventId, 'tag_id': tagId});
    }
    await batch.commit(noResult: true);
  }
}
