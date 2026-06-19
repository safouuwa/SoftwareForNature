/// Join row linking a user to a group (the `user_groups` table).
class UserGroup {
  const UserGroup({
    required this.id,
    required this.userId,
    required this.groupId,
  });

  final int id;
  final int userId;
  final int groupId;

  factory UserGroup.fromMap(Map<String, Object?> map) => UserGroup(
        id:      map['id'] as int,
        userId:  map['user_id'] as int,
        groupId: map['group_id'] as int,
      );

  /// Column map for insert (excludes the auto-increment id).
  Map<String, Object?> toMap() => {
        'user_id':  userId,
        'group_id': groupId,
      };
}
