import '../../models/comment.dart';

abstract interface class CommentRepository {
  /// Comments on [eventId], oldest first.
  Future<List<Comment>> getForEvent(int eventId);

  /// Number of comments per event id. Events with no comments are absent.
  Future<Map<int, int>> countByEvent();

  Future<Comment> add({
    required int eventId,
    required int authorId,
    required String text,
  });
}
