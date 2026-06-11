class Comment {
  const Comment({
    required this.id,
    required this.text,
    required this.authorID,
    required this.timestamp,
  });

  final int id;
  final String text;
  final String authorID;
  final DateTime timestamp;
}
