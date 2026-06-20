class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.startdate,
    required this.enddate,
    required this.mediapath,
    required this.createdById,
    required this.groupId,
    required this.lat,
    required this.lng,
    this.isDeleted = false,
    this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final int categoryId;
  final DateTime startdate;
  final DateTime enddate;
  final String mediapath;
  final int createdById;
  final int groupId;
  final String lat;
  final String lng;

  /// Soft-delete flag: hidden everywhere but kept in the database for recovery.
  final bool isDeleted;

  /// When the event was first created. Null only for rows predating this field.
  final DateTime? createdAt;

  bool get hasImage => mediapath.trim().isNotEmpty;

  factory Event.fromMap(Map<String, Object?> map) => Event(
        id:          map['id'] as int,
        title:       map['title'] as String,
        description: map['description'] as String,
        categoryId:  map['category_id'] as int,
        startdate:   DateTime.parse(map['startdate'] as String),
        enddate:     DateTime.parse(map['enddate'] as String),
        mediapath:   map['mediapath'] as String,
        createdById: map['created_by_id'] as int,
        groupId:     map['group_id'] as int,
        lat:         map['lat'] as String,
        lng:         map['lng'] as String,
        isDeleted:   (map['is_deleted'] as int? ?? 0) == 1,
        createdAt:   map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
      );

  Map<String, Object?> toMap() => {
        'title':         title,
        'description':   description,
        'category_id':   categoryId,
        'startdate':     startdate.toIso8601String(),
        'enddate':       enddate.toIso8601String(),
        'mediapath':     mediapath,
        'created_by_id': createdById,
        'group_id':      groupId,
        'lat':           lat,
        'lng':           lng,
        'is_deleted':    isDeleted ? 1 : 0,
        'created_at':    createdAt?.toIso8601String(),
      };

  Event copyWith({
    int? id,
    String? title,
    String? description,
    int? categoryId,
    DateTime? startdate,
    DateTime? enddate,
    String? mediapath,
    int? createdById,
    int? groupId,
    String? lat,
    String? lng,
    bool? isDeleted,
    DateTime? createdAt,
  }) =>
      Event(
        id:          id ?? this.id,
        title:       title ?? this.title,
        description: description ?? this.description,
        categoryId:  categoryId ?? this.categoryId,
        startdate:   startdate ?? this.startdate,
        enddate:     enddate ?? this.enddate,
        mediapath:   mediapath ?? this.mediapath,
        createdById: createdById ?? this.createdById,
        groupId:     groupId ?? this.groupId,
        lat:         lat ?? this.lat,
        lng:         lng ?? this.lng,
        isDeleted:   isDeleted ?? this.isDeleted,
        createdAt:   createdAt ?? this.createdAt,
      );
}
