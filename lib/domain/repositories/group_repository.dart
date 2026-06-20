import 'package:flutter/material.dart';

import '../../models/group.dart';

abstract interface class GroupRepository {
  Future<List<Group>> getAll();
  Future<Group> create({
    required String name,
    required Color color,
    List<int> memberIds = const [],
  });
  Future<void> update(Group group);

  /// User ids currently assigned to [groupId].
  Future<List<int>> getMemberIds(int groupId);

  /// Replaces the membership of [groupId] with exactly [userIds].
  Future<void> setMembers(int groupId, List<int> userIds);
  Future<Group> getById(int id);
}
