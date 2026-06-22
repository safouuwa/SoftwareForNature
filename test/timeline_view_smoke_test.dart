import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/domain/repositories/category_repository.dart';
import 'package:softwarefornature/domain/repositories/comment_repository.dart';
import 'package:softwarefornature/domain/repositories/event_repository.dart';
import 'package:softwarefornature/domain/repositories/group_repository.dart';
import 'package:softwarefornature/domain/repositories/tag_repository.dart';
import 'package:softwarefornature/domain/repositories/user_repository.dart';
import 'package:softwarefornature/models/models.dart';
import 'package:softwarefornature/views/views.dart';
import 'package:softwarefornature/widgets/timelinelane.dart';

// A single seeded category + event is enough to render a timeline lane.
final _today = DateTime.now();

final _category = Category(
  id: 1,
  name: 'Vulcanic',
  iconPath: 'assets/icons/vulcanic_icon.png',
);

final _group = Group(id: 1, name: 'Volcanology', color: const Color(0xFF8B5CF6));

final _event = Event(
  id: 1,
  title: 'Etna Lava Flow',
  description: 'Active lava effusion.',
  categoryId: 1,
  startdate: DateTime(_today.year, _today.month, _today.day, 6),
  enddate: DateTime(_today.year, _today.month, _today.day, 18),
  mediapath: '',
  createdById: 1,
  groupId: 1,
  lat: '37.73',
  lng: '15.00',
);

// In-memory fakes: reads return the fixed seed data, writes are no-ops. This
// lets a real MainController load without touching SQLite or the disk.
class _FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<Category>> getAll() async => [_category];
  @override
  Future<Category> getById(int id) async => _category;
}

class _FakeEventRepository implements EventRepository {
  @override
  Future<List<Event>> getAll() async => [_event];
  @override
  Future<Map<int, Set<int>>> allTagLinks() async => {};
  @override
  Future<List<int>> getTagIds(int eventId) async => [];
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

class _FakeTagRepository implements TagRepository {
  @override
  Future<List<Tag>> getAll() async => [];
  @override
  Future<Tag> create(String name) async => Tag(id: 1, name: name);
}

class _FakeGroupRepository implements GroupRepository {
  @override
  Future<List<Group>> getAll() async => [_group];
  @override
  Future<Group> getById(int id) async => _group;
  @override
  Future<List<int>> getMemberIds(int groupId) async => [];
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
      Group(id: 1, name: name, color: color);
}

class _FakeUserRepository implements UserRepository {
  @override
  Future<List<User>> getAll() async => [const User(id: 1, name: 'Alice')];
}

class _FakeCommentRepository implements CommentRepository {
  @override
  Future<Map<int, int>> countByEvent() async => {};
  @override
  Future<List<Comment>> getForEvent(int eventId) async => [];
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

MainController _buildController() => MainController(
      _FakeEventRepository(),
      _FakeCategoryRepository(),
      _FakeTagRepository(),
      _FakeGroupRepository(),
      _FakeUserRepository(),
      _FakeCommentRepository(),
    );

void main() {
  testWidgets('TimelineView builds and renders a category lane', (tester) async {
    final controller = _buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<MainController>.value(
        value: controller,
        child: MaterialApp(
          home: Scaffold(
            body: TimelineView(mainController: controller),
          ),
        ),
      ),
    );
    // Let the controller's async _load() complete and repaint.
    await tester.pump();

    // The smoke check: nothing threw while building or loading.
    expect(tester.takeException(), isNull);
    expect(find.byType(TimelineView), findsOneWidget);
    expect(find.byType(TimelineLane), findsWidgets);
    expect(find.text('Vulcanic'), findsWidgets);
  });
}
