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

  Future<List<int>> getMemberIds(int groupId);

  Future<void> setMembers(int groupId, List<int> userIds);
  Future<Group> getById(int id);
}
