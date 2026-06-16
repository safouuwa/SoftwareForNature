class Tag {
  const Tag({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory Tag.fromMap(Map<String, Object?> map) => Tag(
        id:   map['id'] as int,
        name: map['name'] as String,
      );
}
