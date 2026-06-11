class User {
  const User({
    required this.id,
    required this.name,
    required this.groupsID,
  });

  final int id;
  final String name;
  final List<int> groupsID;
}

