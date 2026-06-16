class User {
  const User({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory User.fromMap(Map<String, Object?> map) => User(
        id:   map['id'] as int,
        name: map['name'] as String,
      );
}
