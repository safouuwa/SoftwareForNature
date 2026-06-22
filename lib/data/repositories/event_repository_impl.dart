import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../domain/repositories/event_repository.dart';
import '../../models/event.dart';
import '../../models/event_tag.dart';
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
    // Stamp the creation time at insert unless one was provided.
    final stamped = event.copyWith(createdAt: event.createdAt ?? DateTime.now());
    final id = await db.insert('events', stamped.toMap());
    await _setTags(db, id, tagIds);
    return stamped.copyWith(id: id);
  }

  @override
  Future<void> update(Event event, {List<int> tagIds = const []}) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.update(
        'events',
        event.toMap(),
        where: 'id = ?',
        whereArgs: [event.id],
      );
      // Replace the tag links wholesale — simpler than diffing the set.
      await txn.delete('event_tags', where: 'event_id = ?', whereArgs: [event.id]);
      for (final tagId in tagIds) {
        await txn.insert(
          'event_tags',
          EventTag(id: 0, eventId: event.id, tagId: tagId).toMap(),
        );
      }
    });
  }

  @override
  Future<List<int>> getTagIds(int eventId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'event_tags',
      where: 'event_id = ?',
      whereArgs: [eventId],
    );
    return rows.map(EventTag.fromMap).map((t) => t.tagId).toList();
  }

  @override
  Future<Map<int, Set<int>>> allTagLinks() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('event_tags');
    final result = <int, Set<int>>{};
    for (final row in rows) {
      final link = EventTag.fromMap(row);
      (result[link.eventId] ??= <int>{}).add(link.tagId);
    }
    return result;
  }

  @override
  Future<void> setDeleted(int id, bool isDeleted) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'events',
      {'is_deleted': isDeleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    // Clear referencing rows first so the foreign keys allow the delete.
    await db.transaction((txn) async {
      await txn.delete('event_tags', where: 'event_id = ?', whereArgs: [id]);
      await txn.delete('comments', where: 'event_id = ?', whereArgs: [id]);
      await txn.delete('events', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> _setTags(Database db, int eventId, List<int> tagIds) async {
    if (tagIds.isEmpty) return;
    final batch = db.batch();
    for (final tagId in tagIds) {
      batch.insert(
        'event_tags',
        EventTag(id: 0, eventId: eventId, tagId: tagId).toMap(),
      );
    }
    await batch.commit(noResult: true);
  }
}
