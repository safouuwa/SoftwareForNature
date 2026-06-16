class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconPath,
  });

  final int id;
  final String name;
  final String iconPath;

  factory Category.fromMap(Map<String, Object?> map) => Category(
        id:       map['id'] as int,
        name:     map['name'] as String,
        iconPath: map['icon_path'] as String,
      );
}
