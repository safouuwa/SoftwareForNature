import 'package:flutter/material.dart';

import '../domain/repositories/group_repository.dart';
import '../domain/repositories/user_repository.dart';
import '../models/group.dart';
import '../models/user.dart';

class GroupController extends ChangeNotifier {
  GroupController(this._repository, this._userRepository) {
    _load();
  }

  final GroupRepository _repository;
  final UserRepository _userRepository;

  List<Group> _groups = [];
  List<Group> get groups => List.unmodifiable(_groups);

  List<User> _users = [];
  List<User> get users => List.unmodifiable(_users);

  bool _loading = false;
  bool get loading => _loading;

  Future<void> _load() async {
    _loading = true;
    notifyListeners();
    _groups = await _repository.getAll();
    _users = await _userRepository.getAll();
    _loading = false;
    notifyListeners();
  }

  /// User ids currently assigned to [groupId].
  Future<List<int>> memberIds(int groupId) =>
      _repository.getMemberIds(groupId);

  /// Whether [name] is already taken by another group (case-insensitive).
  /// Pass the edited group's id as [excludeId] so it doesn't clash with itself.
  bool isNameTaken(String name, {int? excludeId}) {
    final n = name.trim().toLowerCase();
    return _groups.any(
      (g) => g.id != excludeId && g.name.trim().toLowerCase() == n,
    );
  }

  /// ARGB values already claimed by groups other than [excludeId].
  Set<int> usedColorValues({int? excludeId}) => _groups
      .where((g) => g.id != excludeId)
      .map((g) => g.color.toARGB32())
      .toSet();

  Future<void> createGroup({
    required String name,
    required Color color,
    List<int> memberIds = const [],
  }) async {
    final group = await _repository.create(
      name: name,
      color: color,
      memberIds: memberIds,
    );
    _groups = [..._groups, group];
    notifyListeners();
  }

  Future<void> updateGroup(Group group, {List<int>? memberIds}) async {
    await _repository.update(group);
    if (memberIds != null) {
      await _repository.setMembers(group.id, memberIds);
    }
    _groups = _groups.map((g) => g.id == group.id ? group : g).toList();
    notifyListeners();
  }
}
