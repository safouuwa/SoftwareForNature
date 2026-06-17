class Comment {
  const Comment({
    required this.id,
    required this.text,
    required this.authorId,
    required this.timestamp,
    required this.eventId,
  });

  final int id;
  final String text;
  final int authorId;
  final DateTime timestamp;
  final int eventId;
}
