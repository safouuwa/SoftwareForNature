import '../../models/comment.dart';

abstract interface class CommentRepository {
  Future<List<Comment>> getForEvent(int eventId);

  /// Comment count per event id; events with none are absent.
  Future<Map<int, int>> countByEvent();

  Future<Comment> add({
    required int eventId,
    required int authorId,
    required String text,
  });
}
