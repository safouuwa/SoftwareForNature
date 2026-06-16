import 'package:flutter/material.dart';

import '../domain/repositories/category_repository.dart';
import '../domain/repositories/event_repository.dart';
import '../domain/repositories/tag_repository.dart';
import '../models/models.dart';

class EventController extends ChangeNotifier {
  EventController(this._eventRepo, this._categoryRepo, this._tagRepo) {
    _load();
  }

  final EventRepository _eventRepo;
  final CategoryRepository _categoryRepo;
  final TagRepository _tagRepo;

  List<Event> _events = [];
  List<Event> get events => List.unmodifiable(_events);

  List<Category> _categories = [];
  List<Category> get categories => List.unmodifiable(_categories);

  List<Tag> _tags = [];
  List<Tag> get tags => List.unmodifiable(_tags);

  bool _loading = false;
  bool get loading => _loading;

  Future<void> _load() async {
    _loading = true;
    notifyListeners();
    // The three reads are independent — run them concurrently.
    final (events, categories, tags) = await (
      _eventRepo.getAll(),
      _categoryRepo.getAll(),
      _tagRepo.getAll(),
    ).wait;
    _events = events;
    _categories = categories;
    _tags = tags;
    _loading = false;
    notifyListeners();
  }

  /// Creates an event. Existing [tagIds] are linked directly; each name in
  /// [newTagNames] is created (or reused if it already exists) before linking.
  Future<void> createEvent(
    Event event, {
    List<int> tagIds = const [],
    List<String> newTagNames = const [],
  }) async {
    final resolved = <int>{...tagIds};
    for (final name in newTagNames) {
      resolved.add(await _ensureTag(name));
    }
    final created = await _eventRepo.create(event, tagIds: resolved.toList());
    _events = [..._events, created];
    notifyListeners();
  }

  /// Returns the id of the tag named [name], creating it if it doesn't exist.
  Future<int> _ensureTag(String name) async {
    final trimmed = name.trim();
    for (final t in _tags) {
      if (t.name.toLowerCase() == trimmed.toLowerCase()) return t.id;
    }
    final tag = await _tagRepo.create(trimmed);
    _tags = [..._tags, tag];
    return tag.id;
  }
}
