import 'dart:math' as math;
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import 'package:flutter/material.dart';

import '../domain/repositories/category_repository.dart';
import '../domain/repositories/comment_repository.dart';
import '../domain/repositories/event_repository.dart';
import '../domain/repositories/group_repository.dart';
import '../domain/repositories/tag_repository.dart';
import '../domain/repositories/user_repository.dart';
import '../models/models.dart';

class MainController extends ChangeNotifier {
  MainController(
    this._eventRepo,
    this._categoryRepo,
    this._tagRepo,
    this._groupRepo,
    this._userRepo,
    this._commentRepo,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    baseTimeView = DateTimeRange(
      start: today,
      end: today.add(const Duration(days: 1)),
    );
    currentTimeView = baseTimeView;
    _load();
  }

  final EventRepository _eventRepo;
  final CategoryRepository _categoryRepo;
  final TagRepository _tagRepo;
  final GroupRepository _groupRepo;
  final UserRepository _userRepo;
  final CommentRepository _commentRepo;

  // TODO: replace with the signed-in user once auth exists.
  static const int currentUserId = 1;

  List<Event> _events = [];
  List<Event> get events => _visibleEvents;

  /// `_events` minus any soft-deleted ones and minus anything excluded by the
  /// active filters — what the map, timeline and minimap render. Deleted events
  /// stay in [_events] (and the database) so they can be recovered.
  List<Event> get _visibleEvents =>
      _events.where((e) => !e.isDeleted && _passesFilters(e)).toList();
  List<Category> _categories = [];
  List<Category> get categories => _categories;

  List<Tag> _tags = [];
  List<Tag> get tags => _tags;

  List<Group> _groups = [];
  List<Group> get groups => _groups;

  List<User> _users = [];
  List<User> get users => _users;

  bool _loading = false;
  bool get loading => _loading;

  Future<void> _load() async {
    _loading = true;
    notifyListeners();
    // All reads are independent — run them concurrently.
    final (events, categories, tags, groups, users, commentCounts, tagLinks) =
        await (
      _eventRepo.getAll(),
      _categoryRepo.getAll(),
      _tagRepo.getAll(),
      _groupRepo.getAll(),
      _userRepo.getAll(),
      _commentRepo.countByEvent(),
      _eventRepo.allTagLinks(),
    ).wait;
    _events = events;
    _categories = categories;
    _tags = tags;
    _groups = groups;
    _users = users;
    _commentCounts = commentCounts;
    _eventTagIds = tagLinks;
    _loading = false;
    notifyListeners();
  }

  /// Comment count keyed by event id, kept in sync as comments are added so the
  /// timeline can show a comment icon without a per-event async lookup.
  Map<int, int> _commentCounts = {};

  int commentCount(Event event) => _commentCounts[event.id] ?? 0;

  // ---- Filtering ----------------------------------------------------------
  // Tag ids per event id, loaded eagerly so filtering doesn't need a per-event
  // async lookup. Kept in sync as events are created/updated.
  Map<int, Set<int>> _eventTagIds = {};

  Duration? _minDuration;
  Duration? _maxDuration;
  Set<int> _filterGroupIds = {};
  Set<int> _filterTagIds = {};
  String _searchQuery = '';

  Duration? get filterMinDuration => _minDuration;
  Duration? get filterMaxDuration => _maxDuration;
  Set<int> get filterGroupIds => _filterGroupIds;
  Set<int> get filterTagIds => _filterTagIds;
  String get searchQuery => _searchQuery;

  // Event id last auto-revealed from a single search match, so we don't keep
  // re-navigating while the user types and the match stays the same.
  int? _lastSearchRevealId;

  /// Updates the free-text search and re-renders. Matches an event when its
  /// title or description contains [query] (case-insensitive). This is separate
  /// from the filter dialog so it doesn't affect [hasActiveFilters].
  ///
  /// When the search narrows to exactly one event, the timeline jumps to that
  /// event so the user sees it immediately.
  void setSearchQuery(String query) {
    final trimmed = query.trim();
    if (trimmed == _searchQuery) return;
    _searchQuery = trimmed;

    final matches = _visibleEvents;
    if (trimmed.isNotEmpty && matches.length == 1) {
      final only = matches.first;
      if (only.id != _lastSearchRevealId) {
        _lastSearchRevealId = only.id;
        _revealOnTimeline(only);
        return;
      }
    } else {
      _lastSearchRevealId = null;
    }
    notifyListeners();
  }

  /// Moves the timeline window to cover [event], highlights it and scrolls its
  /// lane into view.
  void _revealOnTimeline(Event event) {
    var pad = event.enddate.difference(event.startdate) ~/ 10;
    if (pad < const Duration(hours: 1)) pad = const Duration(hours: 1);
    final range = DateTimeRange(
      start: event.startdate.subtract(pad),
      end: event.enddate.add(pad),
    );
    updateBaseTimeView(range);
    updateCurrentTimeView(range);
    collapsedCategories.remove(event.categoryId);
    highlightedEvent = event;
    notifyListeners();
    // Triggers TimelineView's listener, which scrolls the lane into view.
    timelineRevealTick.value++;
  }

  /// Whether any filter is narrowing the visible events.
  bool get hasActiveFilters =>
      _minDuration != null ||
      _maxDuration != null ||
      _filterGroupIds.isNotEmpty ||
      _filterTagIds.isNotEmpty;

  /// Replaces the active filters and re-renders. Pass empty/null values to
  /// clear an individual filter. Events must satisfy every set filter (AND);
  /// within the group and tag filters, matching any selected value passes (OR).
  void applyFilters({
    Duration? minDuration,
    Duration? maxDuration,
    Set<int> groupIds = const {},
    Set<int> tagIds = const {},
  }) {
    _minDuration = minDuration;
    _maxDuration = maxDuration;
    _filterGroupIds = {...groupIds};
    _filterTagIds = {...tagIds};
    notifyListeners();
  }

  /// Clears all filters.
  void resetFilters() {
    _minDuration = null;
    _maxDuration = null;
    _filterGroupIds = {};
    _filterTagIds = {};
    notifyListeners();
  }

  bool _passesFilters(Event event) {
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      final matches = event.title.toLowerCase().contains(query) ||
          event.description.toLowerCase().contains(query);
      if (!matches) return false;
    }
    if (_filterGroupIds.isNotEmpty &&
        !_filterGroupIds.contains(event.groupId)) {
      return false;
    }
    if (_filterTagIds.isNotEmpty) {
      final tags = _eventTagIds[event.id] ?? const <int>{};
      if (!_filterTagIds.any(tags.contains)) return false;
    }
    final duration = event.enddate.difference(event.startdate);
    if (_minDuration != null && duration < _minDuration!) return false;
    if (_maxDuration != null && duration > _maxDuration!) return false;
    return true;
  }

  Event? highlightedEvent;

  bool isHighlighted(Event event) => highlightedEvent?.id == event.id;

  void markHighlightedEvent(Event event) {
    highlightedEvent = event;
    notifyListeners();
  }

  final ValueNotifier<int> timelineRevealTick = ValueNotifier(0);

  void toggleEventSelection(Event event, {bool revealInTimeline = false}) {
    if (highlightedEvent?.id == event.id) {
      highlightedEvent = null;
      detailsEvent = null;
      resetMapView();
      notifyListeners();
    } else {
      highlightedEvent = event;
      detailsEvent = event;
      zoomToLocation(LatLng(double.parse(event.lat), double.parse(event.lng)));
      if (revealInTimeline) {
        collapsedCategories.remove(event.categoryId);
        timelineRevealTick.value++;
      }
      notifyListeners();
    }
  }

  void resetMapView() {
    flutterMapController.move(const LatLng(50.0, 65.0), 2.3);
  }

  Event? detailsEvent;

  void closeEventDetails() {
    detailsEvent = null;
    highlightedEvent = null;
    resetMapView();
    notifyListeners();
  }

  /// Tap outside the panel just closes it; the event's [Event.isDeleted] state
  /// (set via the delete/recover button) is already persisted.
  void dismissEventDetails() => closeEventDetails();

  /// Flips the soft-delete flag on the open event. A deleted event is hidden
  /// from the map, timeline and minimap but stays in the database, so toggling
  /// it back makes it reappear everywhere.
  Future<void> toggleEventDeleted() async {
    final event = detailsEvent;
    if (event == null) return;
    final updated = event.copyWith(isDeleted: !event.isDeleted);
    await _eventRepo.setDeleted(updated.id, updated.isDeleted);
    _events = _events.map((e) => e.id == updated.id ? updated : e).toList();
    detailsEvent = updated;
    if (highlightedEvent?.id == updated.id) highlightedEvent = updated;
    notifyListeners();
  }

  Category? getCategoryForEvent(Event event) {
    for (final category in _categories) {
      if (category.id == event.categoryId) return category;
    }
    return null;
  }

  User? getCreatorForEvent(Event event) => userById(event.createdById);

  User? userById(int id) {
    for (final user in _users) {
      if (user.id == id) return user;
    }
    return null;
  }

  /// Comments on [eventId], oldest first.
  Future<List<Comment>> commentsForEvent(int eventId) =>
      _commentRepo.getForEvent(eventId);

  /// Adds [text] as a comment on [eventId] authored by the current user.
  Future<Comment> addComment(int eventId, String text) async {
    final comment = await _commentRepo.add(
      eventId: eventId,
      authorId: currentUserId,
      text: text.trim(),
    );
    _commentCounts[eventId] = (_commentCounts[eventId] ?? 0) + 1;
    notifyListeners();
    return comment;
  }

  List<Event> selectedEvents = [];

  void toggleSelectedEvents(Event event) {
    if (selectedEvents.any((e) => e.id == event.id)) {
      selectedEvents.removeWhere((e) => e.id == event.id);
    } else {
      selectedEvents.add(event);
    }
    notifyListeners();
  }

  void resetTimelineSettings() {
    highlightedEvent = null;
    detailsEvent = null;
    selectedEvents = [];
    currentTimeView = baseTimeView;
    _categories = [..._categories]..sort((a, b) => a.id.compareTo(b.id));
    collapsedCategories = {};
    zoomToLocation(LatLng(60.0, 65.0), zoom: 0);
    notifyListeners();
  }

  // Keyed by category id. ListView disposes lane state when out of view, so
  // collapse state lives here rather than in the lane widget.
  Set<int> collapsedCategories = <int>{};

  bool isCollapsed(Category category) =>
      collapsedCategories.contains(category.id);

  void toggleCollapsed(Category category) {
    if (!collapsedCategories.remove(category.id)) {
      collapsedCategories.add(category.id);
    }
    notifyListeners();
  }

  void shiftToTop(Category category) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index <= 0) return;

    final updated = List<Category>.from(_categories);
    final item = updated.removeAt(index);
    updated.insert(0, item);
    _categories = updated;
    notifyListeners();
  }

  Group? getGroupForEvent(Event event) {
    for (final group in _groups) {
      if (group.id == event.groupId) return group;
    }
    return null;
  }

  late DateTimeRange currentTimeView;
  late DateTimeRange baseTimeView;

  static const Duration _viewUpdateInterval = Duration(milliseconds: 32);
  DateTime _lastViewNotify = DateTime.fromMillisecondsSinceEpoch(0);

  void updateCurrentTimeView(
    DateTimeRange newTimeView, {
    bool throttle = false,
  }) {
    currentTimeView = _clampRangeTo(newTimeView, baseTimeView);

    if (throttle &&
        DateTime.now().difference(_lastViewNotify) < _viewUpdateInterval) {
      return;
    }

    _lastViewNotify = DateTime.now();
    notifyListeners();
  }

  void flushCurrentTimeView() {
    _lastViewNotify = DateTime.now();
    notifyListeners();
  }

  void updateBaseTimeView(DateTimeRange newBaseView) {
    final previousBase = baseTimeView;
    baseTimeView = newBaseView;
    final delta = baseTimeView.start.difference(previousBase.start);
    final shiftedCurrent = DateTimeRange(
      start: currentTimeView.start.add(delta),
      end: currentTimeView.end.add(delta),
    );
    currentTimeView = _clampRangeTo(shiftedCurrent, baseTimeView);
    notifyListeners();
  }

  DateTimeRange _clampRangeTo(DateTimeRange range, DateTimeRange bounds) {
    final start = range.start.isBefore(bounds.start)
        ? bounds.start
        : range.start;
    final end = range.end.isAfter(bounds.end) ? bounds.end : range.end;

    if (end.isBefore(start)) {
      return DateTimeRange(start: start, end: start);
    }

    return DateTimeRange(start: start, end: end);
  }

  double positionForRangeIn(DateTime start, DateTimeRange range, double width) {
    final durationMs = range.duration.inMilliseconds.toDouble().clamp(
      1,
      double.infinity,
    );
    final offsetMs = start.difference(range.start).inMilliseconds.toDouble();

    return (offsetMs / durationMs) * width;
  }

  double widthForRangeIn(
    DateTime start,
    DateTime end,
    DateTimeRange range,
    double width,
  ) {
    final durationMs = range.duration.inMilliseconds.toDouble().clamp(
      1,
      double.infinity,
    );
    final rangeDurationMs = end.difference(start).inMilliseconds.toDouble();
    final rangeWidth = (rangeDurationMs / durationMs) * width;

    return math.max(rangeWidth, 12);
  }

  DateTimeRange rangeFromPixelsIn({
    required double leftPx,
    required double widthPx,
    required double totalWidth,
    required DateTimeRange range,
  }) {
    final durationMs = range.duration.inMilliseconds.toDouble().clamp(
      1,
      double.infinity,
    );
    final startMs = (leftPx / totalWidth) * durationMs;
    final endMs = ((leftPx + widthPx) / totalWidth) * durationMs;
    final start = range.start.add(Duration(milliseconds: startMs.round()));
    final end = range.start.add(Duration(milliseconds: endMs.round()));

    return _clampRangeTo(DateTimeRange(start: start, end: end), range);
  }

  List<Event> getEventsForRow(Category category) {
    return _visibleEvents.where((event) {
      if (event.categoryId != category.id) return false;
      return event.startdate.isBefore(currentTimeView.end) &&
          event.enddate.isAfter(currentTimeView.start);
    }).toList();
  }

  DateTimeRange clampToView(DateTime start, DateTime end) {
    final clampedStart = start.isBefore(currentTimeView.start)
        ? currentTimeView.start
        : start;
    final clampedEnd = end.isAfter(currentTimeView.end)
        ? currentTimeView.end
        : end;

    return DateTimeRange(start: clampedStart, end: clampedEnd);
  }

  double positionFor(DateTime start, double timelineWidth) {
    final viewDurationMs = currentTimeView.duration.inMilliseconds
        .toDouble()
        .clamp(1, double.infinity);
    final offsetMs = start
        .difference(currentTimeView.start)
        .inMilliseconds
        .toDouble();

    return (offsetMs / viewDurationMs) * timelineWidth;
  }

  double widthFor(DateTime start, DateTime end, double timelineWidth) {
    final viewDurationMs = currentTimeView.duration.inMilliseconds
        .toDouble()
        .clamp(1, double.infinity);
    final eventDurationMs = end.difference(start).inMilliseconds.toDouble();
    final width = (eventDurationMs / viewDurationMs) * timelineWidth;

    return math.max(width, 12);
  }

  List<Event> currentEventsInView() {
    return _visibleEvents.where((event) {
      return event.startdate.isBefore(baseTimeView.end) &&
          event.enddate.isAfter(baseTimeView.start);
    }).toList();
  }

  static const double maxZoom = 19.0;

  final fm.MapController flutterMapController = fm.MapController();

  final Map<String, int> _currentEventIndex = {};
  final Map<String, int> _clusterEventIndex = {};
  double _zoom = 3.2;

  // Only events currently shown on the timeline are eligible for a pin.
  List<Event> eventsForLocation(LatLng point) => currentEventsInView()
      .where(
        (event) =>
            double.parse(event.lat) == point.latitude &&
            double.parse(event.lng) == point.longitude,
      )
      .toList();

  int currentIndexForLocation(String id) => _currentEventIndex[id] ?? 0;

  Event? currentEventForLocation(LatLng point) {
    final events = eventsForLocation(point);
    if (events.isEmpty) return null;
    return events[currentIndexForLocation(point.toString())];
  }

  bool isAdvanced(LatLng point) => eventsForLocation(point).length > 1;

  void onZoomChanged(double zoom) {
    if (_zoom == zoom) return;
    _zoom = zoom;
    notifyListeners();
  }

  int clusterEventIndex(String key) => _clusterEventIndex[key] ?? 0;

  void navigateCluster(String key, int totalEvents, int direction) {
    if (totalEvents == 0) return;
    final current = _clusterEventIndex[key] ?? 0;
    _clusterEventIndex[key] = (current + direction + totalEvents) % totalEvents;
    notifyListeners();
  }

  void zoomToLocation(LatLng point, {double zoom = 8.0}) {
    flutterMapController.move(point, zoom.clamp(0.0, maxZoom));
  }

  void zoomInBy(int levels, LatLng center) {
    final newZoom = (flutterMapController.camera.zoom + levels).clamp(
      0.0,
      maxZoom,
    );
    flutterMapController.move(center, newZoom);
  }

  void navigateMarker(LatLng point, int direction) {
    final total = eventsForLocation(point).length;
    if (total == 0) return;
    final current = _currentEventIndex[point.toString()] ?? 0;
    _currentEventIndex[point.toString()] =
        (current + direction + total) % total;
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
    _eventTagIds[created.id] = resolved;
    notifyListeners();
  }

  /// Updates an existing event, resolving [newTagNames] like [createEvent].
  Future<void> updateEvent(
    Event event, {
    List<int> tagIds = const [],
    List<String> newTagNames = const [],
  }) async {
    final resolved = <int>{...tagIds};
    for (final name in newTagNames) {
      resolved.add(await _ensureTag(name));
    }
    await _eventRepo.update(event, tagIds: resolved.toList());
    _events = _events.map((e) => e.id == event.id ? event : e).toList();
    _eventTagIds[event.id] = resolved;
    if (highlightedEvent?.id == event.id) highlightedEvent = event;
    if (detailsEvent?.id == event.id) detailsEvent = event;
    notifyListeners();
  }

  /// Tag ids currently linked to [eventId].
  Future<List<int>> tagIdsForEvent(int eventId) =>
      _eventRepo.getTagIds(eventId);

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

  /// User ids currently assigned to [groupId].
  Future<List<int>> memberIds(int groupId) =>
      _groupRepo.getMemberIds(groupId);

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
    final group = await _groupRepo.create(
      name: name,
      color: color,
      memberIds: memberIds,
    );
    _groups = [..._groups, group];
    notifyListeners();
  }

  Future<void> updateGroup(Group group, {List<int>? memberIds}) async {
    await _groupRepo.update(group);
    if (memberIds != null) {
      await _groupRepo.setMembers(group.id, memberIds);
    }
    _groups = _groups.map((g) => g.id == group.id ? group : g).toList();
    notifyListeners();
  }
}
