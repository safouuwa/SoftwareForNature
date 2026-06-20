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

  factory Comment.fromMap(Map<String, Object?> map) => Comment(
        id:        map['id'] as int,
        text:      map['text'] as String,
        authorId:  map['author_id'] as int,
        timestamp: DateTime.parse(map['timestamp'] as String),
        eventId:   map['event_id'] as int,
      );
}
