import 'dart:math' as math;
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import 'package:flutter/material.dart';

class MainController extends ChangeNotifier {
  MainController() {
    _initData();
    rebuildFullTimeRange();
  }
  List<String> categories = [
    'Vulcanic',
    'Glacial',
    'Tropical',
    'Temperate',
    'Seismological',
  ];

  List<Map<String, String>> groups = [
    {'Name': 'Group 1', 'Description': 'Description of Group 1', 'Color': '0xff0000ff'},
    {'Name': 'Group 2', 'Description': 'Description of Group 2', 'Color': '0xff008000'},
    {'Name': 'Group 3', 'Description': 'Description of Group 3', 'Color': '0xff800000'},
  ];

  // Managing timelinelane collapse from here, since ListView disposes their own states when lane is out of view
  final Set<String> _collapsedCategories = <String>{};

  bool isCollapsed(String category) =>
      _collapsedCategories.contains(category);

  void toggleCollapsed(String category) {
    if (!_collapsedCategories.remove(category)) {
      _collapsedCategories.add(category);
    }
    notifyListeners();
  }

  shiftToTop(String category) {
    final index = categories.indexOf(category);
    if (index == -1) return;

    final newIndex = 0;
    if (newIndex == index) return;

    final updated = List<String>.from(categories);
    final item = updated.removeAt(index);
    updated.insert(newIndex, item);
    categories = updated;
    notifyListeners();
  }

  Map<String, String>? getGroupForEvent(Map<String, String> event) {
    final groupName = event['Group'];
    if (groupName == null) {
      return null;
    }

    return groups.firstWhere(
      (group) => group['Name'] == groupName,
      orElse: () => {'Name': groupName, 'Description': '', 'Color': '0xff0000ff'},
    );
  }

  DateTimeRange currentTimeView = DateTimeRange(
    start: DateTime(2024, 1, 1, 0, 0, 0),
    end: DateTime(2024, 1, 2, 0, 0, 0),
  );

  DateTimeRange baseTimeView = DateTimeRange(
    start: DateTime(2024, 1, 1, 0, 0, 0),
    end: DateTime(2024, 1, 2, 0, 0, 0),
  );

  DateTimeRange fullTimeRange = DateTimeRange(
    start: DateTime(2024, 1, 1, 0, 0, 0),
    end: DateTime(2024, 1, 2, 0, 0, 0),
  );

  void updateCurrentTimeView(DateTimeRange newTimeView) {
    currentTimeView = _clampRangeTo(newTimeView, baseTimeView);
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

  void rebuildFullTimeRange() {
    DateTime? minStart;
    DateTime? maxEnd;

    for (final event in events) {
      final startRaw = event['StartDate'];
      final endRaw = event['EndDate'];

      if (startRaw == null || endRaw == null) {
        continue;
      }

      final start = DateTime.parse(startRaw);
      final end = DateTime.parse(endRaw);

      if (minStart == null || start.isBefore(minStart)) {
        minStart = start;
      }

      if (maxEnd == null || end.isAfter(maxEnd)) {
        maxEnd = end;
      }
    }

    if (minStart == null || maxEnd == null) {
      fullTimeRange = baseTimeView;
      return;
    }

    fullTimeRange = DateTimeRange(start: minStart, end: maxEnd);
    currentTimeView = _clampRangeTo(currentTimeView, baseTimeView);
  }

  DateTimeRange _clampRangeTo(DateTimeRange range, DateTimeRange bounds) {
    final start =
        range.start.isBefore(bounds.start) ? bounds.start : range.start;
    final end = range.end.isAfter(bounds.end) ? bounds.end : range.end;

    if (end.isBefore(start)) {
      return DateTimeRange(start: start, end: start);
    }

    return DateTimeRange(start: start, end: end);
  }

  double positionForRangeIn(
    DateTime start,
    DateTimeRange range,
    double width,
  ) {
    final durationMs =
        range.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final offsetMs = start.difference(range.start).inMilliseconds.toDouble();

    return (offsetMs / durationMs) * width;
  }

  double widthForRangeIn(
    DateTime start,
    DateTime end,
    DateTimeRange range,
    double width,
  ) {
    final durationMs =
        range.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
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
    final durationMs =
        range.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final startMs = (leftPx / totalWidth) * durationMs;
    final endMs = ((leftPx + widthPx) / totalWidth) * durationMs;
    final start = range.start.add(Duration(milliseconds: startMs.round()));
    final end = range.start.add(Duration(milliseconds: endMs.round()));

    return _clampRangeTo(DateTimeRange(start: start, end: end), range);
  }

  List<Map<String, String>> events = [
    {
      'Name': 'Event 0',
      'StartDate': '2024-01-01 00:00:00',
      'EndDate': '2024-01-01 05:00:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
      'Group': 'Group 1',
      'lat': '52.5', 
      'lng': '13.4'
    },
    {
      'Name': 'Event 1',
      'StartDate': '2024-01-01 06:00:00',
      'EndDate': '2024-01-01 07:00:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
      'Group': 'Group 2',
      'lat': '55.7', 'lng': '37.6'
    },
    {
      'Name': 'Event 2.1',
      'StartDate': '2024-01-01 06:00:00',
      'EndDate': '2024-01-01 07:00:00',
      'Description': 'Description of Event 1',
      'Category': 'Glacial',
      'Group': 'Group 2',
      'lat': '39.9', 'lng': '32.9'
    },
    {
      'Name': 'Event 1/2',
      'StartDate': '2024-01-01 06:10:00',
      'EndDate': '2024-01-01 07:10:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
      'Group': 'Group 1',
      'lat': '51.2', 'lng': '71.5'
    },
    {
      'Name': 'Event 1/3',
      'StartDate': '2024-01-01 06:30:00',
      'EndDate': '2024-01-01 07:30:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
      'Group': 'Group 1',
      'lat': '43.2', 'lng': '76.9'
    },
    {
      'Name': 'Event 1/4',
      'StartDate': '2024-01-01 07:15:00',
      'EndDate': '2024-01-01 08:30:00',
      'Description': 'Description of Event 1',
      'Category': 'Vulcanic',
      'Group': 'Group 1',
      'lat': '55.0', 'lng': '82.9'
    },
    {
      'Name': 'Event 2',
      'StartDate': '2024-01-01 08:00:00',
      'EndDate': '2024-01-01 09:30:00',
      'Description': 'Description of Event 2',
      'Category': 'Glacial',
      'Group': 'Group 2',
      'lat': '43.8', 'lng': '87.6'
    },
    {
      'Name': 'Event 3',
      'StartDate': '2024-01-01 10:00:00',
      'EndDate': '2024-01-01 11:00:00',
      'Description': 'Description of Event 3',
      'Category': 'Tropical',
      'Group': 'Group 3',
      'lat': '52.5', 'lng': '13.4'
    },
    {
      'Name': 'Event 4',
      'StartDate': '2024-01-02 06:00:00',
      'EndDate': '2024-01-02 07:00:00',
      'Description': 'Description of Event 4',
      'Category': 'Vulcanic',
      'Group': 'Group 1',
      'lat': '55.7', 'lng': '37.6'
    },
  ];

  List<Map<String, String>> getEventsForRow(String category) {
    return events.where((event) {
      final startDate = event['StartDate'];
      final endDate = event['EndDate'];

      if (event['Category'] != category || startDate == null || endDate == null) {
        return false;
      }

      final start = DateTime.parse(startDate);
      final end = DateTime.parse(endDate);

      return start.isBefore(currentTimeView.end) &&
          end.isAfter(currentTimeView.start);
    }).toList();
  }

  DateTimeRange clampToView(DateTime start, DateTime end) {
    final clampedStart =
        start.isBefore(currentTimeView.start) ? currentTimeView.start : start;
    final clampedEnd =
        end.isAfter(currentTimeView.end) ? currentTimeView.end : end;

    return DateTimeRange(start: clampedStart, end: clampedEnd);
  }

  double positionFor(DateTime start, double timelineWidth) {
    final viewDurationMs =
        currentTimeView.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final offsetMs =
        start.difference(currentTimeView.start).inMilliseconds.toDouble();

    return (offsetMs / viewDurationMs) * timelineWidth;
  }

  double widthFor(DateTime start, DateTime end, double timelineWidth) {
    final viewDurationMs =
        currentTimeView.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final eventDurationMs = end.difference(start).inMilliseconds.toDouble();
    final width = (eventDurationMs / viewDurationMs) * timelineWidth;

    return math.max(width, 12);
  }


  // map part
  static const double maxZoom = 19.0;


  final fm.MapController flutterMapController = fm.MapController();

  static const _group1 = 'group1';
  static const _group2 = 'group2';

  List<Map<String, String>> _locations = const [];
  Map<String, List<Map<String, String>>> _locationEvents = const {};
  final Map<String, int> _currentEventIndex = {};
  final Map<String, int> _clusterEventIndex = {};
  double _zoom = 3.2;

  List<Map<String, String>> get locations => _locations;
  double get zoom => _zoom;

  List<Map<String, String>> eventsForLocation(String id) =>
      _locationEvents[id] ?? const [];

  int currentIndexForLocation(String id) => _currentEventIndex[id] ?? 0;

  Map<String, String> currentEventForLocation(String id) {
    final events = eventsForLocation(id);
    if (events.isEmpty) return const {};
    return events[currentIndexForLocation(id)];
  }

  bool isAdvanced(String id) => eventsForLocation(id).length > 1;

  Map<String, String>? groupById(String id) {
    for (final g in groups) {
      if (g['id'] == id) return g;
    }
    return null;
  }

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
    final newZoom =
        (flutterMapController.camera.zoom + levels).clamp(0.0, maxZoom);
    flutterMapController.move(center, newZoom);
  }

  void navigateMarker(String id, int direction) {
    final total = eventsForLocation(id).length;
    if (total == 0) return;
    final current = _currentEventIndex[id] ?? 0;
    _currentEventIndex[id] = (current + direction + total) % total;
    notifyListeners();
  }

  void _initData() {
    _locations = const [
      {'id': 'berlin', 'name': 'Berlin', 'lat': '52.5', 'lng': '13.4'},
      {'id': 'moscow', 'name': 'Moscow', 'lat': '55.7', 'lng': '37.6'},
      {'id': 'ankara', 'name': 'Ankara', 'lat': '39.9', 'lng': '32.9'},
      {'id': 'astana', 'name': 'Astana', 'lat': '51.2', 'lng': '71.5'},
      {'id': 'almaty', 'name': 'Almaty', 'lat': '43.2', 'lng': '76.9'},
      {'id': 'novosibirsk', 'name': 'Novosibirsk', 'lat': '55.0', 'lng': '82.9'},
      {'id': 'urumqi', 'name': 'Urumqi', 'lat': '43.8', 'lng': '87.6'},
    ];
    _locationEvents = {
      'berlin': const [
        {'id': 'e1', 'name': 'Event 1', 'groupId': _group1, 'startMinutes': '60', 'endMinutes': '240'},
      ],
      'moscow': const [
        {'id': 'e2', 'name': 'Event 2', 'groupId': _group1, 'startMinutes': '120', 'endMinutes': '300'},
      ],
      'ankara': const [
        {'id': 'e3', 'name': 'Event 3', 'groupId': _group2, 'startMinutes': '180', 'endMinutes': '420'},
      ],
      'astana': const [
        {'id': 'e4', 'name': 'Event 4', 'groupId': _group2, 'startMinutes': '0', 'endMinutes': '180'},
      ],
      'almaty': const [
        {'id': 'e5', 'name': 'Event 5', 'groupId': _group1, 'startMinutes': '240', 'endMinutes': '420'},
      ],
      'novosibirsk': const [
        {'id': 'e6', 'name': 'Event 6', 'groupId': _group1, 'startMinutes': '300', 'endMinutes': '480'},
      ],
      'urumqi': _buildAdvancedEvents(),
    };
  }

  static List<Map<String, String>> _buildAdvancedEvents() {
    return List.generate(20, (i) {
      final groupId = i.isEven ? _group1 : _group2;
      final start = (i * 60) % 1200;
      final end = (start + 90 + (i % 3) * 30).clamp(0, 1440);
      return {
        'id': 'e7_$i',
        'name': 'Event ${i + 1}',
        'groupId': groupId,
        'startMinutes': '$start',
        'endMinutes': '$end',
      };
    });
  }
}