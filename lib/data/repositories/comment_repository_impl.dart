import '../../domain/repositories/comment_repository.dart';
import '../../models/comment.dart';
import '../database_helper.dart';

class CommentRepositoryImpl implements CommentRepository {
  @override
  Future<List<Comment>> getForEvent(int eventId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'comments',
      where: 'event_id = ?',
      whereArgs: [eventId],
      orderBy: 'timestamp',
    );
    return rows.map(Comment.fromMap).toList();
  }

  @override
  Future<Map<int, int>> countByEvent() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT event_id, COUNT(*) AS count FROM comments GROUP BY event_id',
    );
    return {
      for (final row in rows) row['event_id'] as int: row['count'] as int,
    };
  }

  @override
  Future<Comment> add({
    required int eventId,
    required int authorId,
    required String text,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final timestamp = DateTime.now();
    final id = await db.insert('comments', {
      'text': text,
      'author_id': authorId,
      'timestamp': timestamp.toIso8601String(),
      'event_id': eventId,
    });
    return Comment(
      id: id,
      text: text,
      authorId: authorId,
      timestamp: timestamp,
      eventId: eventId,
    );
  }
}
