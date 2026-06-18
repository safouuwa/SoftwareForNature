/// Join row linking an event to a tag (the `event_tags` table).
class EventTag {
  const EventTag({
    required this.id,
    required this.eventId,
    required this.tagId,
  });

  final int id;
  final int eventId;
  final int tagId;

  factory EventTag.fromMap(Map<String, Object?> map) => EventTag(
        id:      map['id'] as int,
        eventId: map['event_id'] as int,
        tagId:   map['tag_id'] as int,
      );

  /// Column map for insert (excludes the auto-increment id).
  Map<String, Object?> toMap() => {
        'event_id': eventId,
        'tag_id':   tagId,
      };
}
