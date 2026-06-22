import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/domain/repositories/category_repository.dart';
import 'package:softwarefornature/domain/repositories/comment_repository.dart';
import 'package:softwarefornature/domain/repositories/event_repository.dart';
import 'package:softwarefornature/domain/repositories/group_repository.dart';
import 'package:softwarefornature/domain/repositories/tag_repository.dart';
import 'package:softwarefornature/domain/repositories/user_repository.dart';
import 'package:softwarefornature/models/models.dart';


final DateTime _today = DateTime.now();
DateTime _at(int dayOffset, int hour) =>
    DateTime(_today.year, _today.month, _today.day + dayOffset, hour);

final List<Category> seedCategories = [
  Category(id: 1, name: 'Vulcanic', iconPath: 'assets/icons/vulcanic_icon.png'),
  Category(id: 2, name: 'Seismologic',
      iconPath: 'assets/icons/seismologic_icon.png'),
  Category(id: 3, name: 'Geological',
      iconPath: 'assets/icons/geological_icon.png'),
];

final List<Group> seedGroups = [
  Group(id: 1, name: 'Volcanology', color: const Color(0xFF8B5CF6)),
  Group(id: 2, name: 'Climate Watch', color: const Color(0xFF06B6D4)),
];

final List<Tag> seedTags = [
  Tag(id: 1, name: 'urgent'),
  Tag(id: 2, name: 'monitoring'),
];

final List<User> seedUsers = [
  const User(id: 1, name: 'Alice Johnson'),
  const User(id: 2, name: 'Bob Smith'),
];

final List<Event> seedEvents = [
  Event(
    id: 1,
    title: 'Etna Lava Flow',
    description: 'Active lava effusion on the south-eastern flank of Etna.',
    categoryId: 1,
    startdate: _at(-1, 6),
    enddate: _at(2, 18),
    mediapath: '',
    createdById: 1,
    groupId: 1,
    lat: '37.73',
    lng: '15.00',
  ),
  Event(
    id: 2,
    title: 'Yellowstone Caldera Unrest',
    description: 'Elevated seismic swarm beneath the Yellowstone supervolcano.',
    categoryId: 2,
    startdate: _at(0, 0),
    enddate: _at(3, 0),
    mediapath: '',
    createdById: 1,
    groupId: 2,
    lat: '44.43',
    lng: '-110.59',
  ),
  Event(
    id: 3,
    title: 'Iceland Fissure Eruption',
    description: 'New fissure opening along the Reykjanes peninsula.',
    categoryId: 3,
    startdate: _at(-2, 10),
    enddate: _at(1, 10),
    mediapath: '',
    createdById: 2,
    groupId: 1,
    lat: '63.88',
    lng: '-22.27',
  ),
];

// Event 1 is tagged "urgent" so tag-based filters have something to match.
final Map<int, Set<int>> seedTagLinks = {
  1: {1},
};

class FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<Category>> getAll() async => seedCategories;
  @override
  Future<Category> getById(int id) async =>
      seedCategories.firstWhere((c) => c.id == id);
}

class FakeEventRepository implements EventRepository {
  @override
  Future<List<Event>> getAll() async => seedEvents;
  @override
  Future<Map<int, Set<int>>> allTagLinks() async => seedTagLinks;
  @override
  Future<List<int>> getTagIds(int eventId) async =>
      seedTagLinks[eventId]?.toList() ?? const [];
  @override
  Future<Event> create(Event event, {List<int> tagIds = const []}) async =>
      event;
  @override
  Future<void> update(Event event, {List<int> tagIds = const []}) async {}
  @override
  Future<void> setDeleted(int id, bool isDeleted) async {}
  @override
  Future<void> delete(int id) async {}
}

class FakeTagRepository implements TagRepository {
  @override
  Future<List<Tag>> getAll() async => seedTags;
  @override
  Future<Tag> create(String name) async => Tag(id: 99, name: name);
}

class FakeGroupRepository implements GroupRepository {
  @override
  Future<List<Group>> getAll() async => seedGroups;
  @override
  Future<Group> getById(int id) async =>
      seedGroups.firstWhere((g) => g.id == id);
  @override
  Future<List<int>> getMemberIds(int groupId) async => const [];
  @override
  Future<void> setMembers(int groupId, List<int> userIds) async {}
  @override
  Future<void> update(Group group) async {}
  @override
  Future<Group> create({
    required String name,
    required Color color,
    List<int> memberIds = const [],
  }) async =>
      Group(id: 99, name: name, color: color);
}

class FakeUserRepository implements UserRepository {
  @override
  Future<List<User>> getAll() async => seedUsers;
}

class FakeCommentRepository implements CommentRepository {
  @override
  Future<Map<int, int>> countByEvent() async => const {};
  @override
  Future<List<Comment>> getForEvent(int eventId) async => const [];
  @override
  Future<Comment> add({
    required int eventId,
    required int authorId,
    required String text,
  }) async =>
      Comment(
        id: 1,
        text: text,
        authorId: authorId,
        timestamp: DateTime.now(),
        eventId: eventId,
      );
}

MainController buildMainController() => MainController(
      FakeEventRepository(),
      FakeCategoryRepository(),
      FakeTagRepository(),
      FakeGroupRepository(),
      FakeUserRepository(),
      FakeCommentRepository(),
    );

ReportController buildReportController() => ReportController(
      FakeCategoryRepository(),
      FakeGroupRepository(),
    );
