import 'package:flutter/material.dart';

import '../../domain/repositories/group_repository.dart';
import '../../models/group.dart';
import '../../models/users_groups.dart';
import '../database_helper.dart';

class GroupRepositoryImpl implements GroupRepository {
  @override
  Future<List<Group>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('groups', orderBy: 'id');
    return rows.map(Group.fromMap).toList();
  }

  @override
  Future<Group> create({
    required String name,
    required Color color,
    List<int> memberIds = const [],
  }) async {
    final db = await DatabaseHelper.instance.database;
    final id = await db.insert('groups', {
      'name': name,
      'color': color.toARGB32(),
    });
    // A brand-new group has no members to clear, so only touch user_groups
    // when there's actually something to insert.
    if (memberIds.isNotEmpty) {
      await setMembers(id, memberIds);
    }
    return Group(id: id, name: name, color: color);
  }

  @override
  Future<void> update(Group group) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'groups',
      {'name': group.name, 'color': group.color.toARGB32()},
      where: 'id = ?',
      whereArgs: [group.id],
    );
  }

  @override
  Future<List<int>> getMemberIds(int groupId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'user_groups',
      where: 'group_id = ?',
      whereArgs: [groupId],
    );
    return rows.map(UserGroup.fromMap).map((m) => m.userId).toList();
  }

  @override
  Future<void> setMembers(int groupId, List<int> userIds) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.delete(
        'user_groups',
        where: 'group_id = ?',
        whereArgs: [groupId],
      );
      for (final userId in userIds) {
        await txn.insert(
          'user_groups',
          UserGroup(id: 0, userId: userId, groupId: groupId).toMap(),
        );
      }
    });
  }

  @override
  Future<Group> getById(int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('groups', orderBy: 'id', where: 'id == $id');
    return rows.map(Group.fromMap).first;
  }
}
