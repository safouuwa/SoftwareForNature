import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../models/models.dart';

class MapController extends ChangeNotifier {
  MapController() {
    _initData();
  }

  static const double maxZoom = 19.0;

  final fm.MapController flutterMapController = fm.MapController();

  List<Group> groups = [];
  List<Event> events = [];

  final Map<String, int> _currentEventIndex = {};
  final Map<String, int> _clusterEventIndex = {};
  double _zoom = 3.2;

  double get zoom => _zoom;

  // Unique lat/lng points derived from all events (no duplicate coordinates).
  List<({String lat, String lng})> get locationPoints {
    final seen = <String>{};
    final result = <({String lat, String lng})>[];
    for (final e in events) {
      if (seen.add('${e.lat},${e.lng}')) {
        result.add((lat: e.lat, lng: e.lng));
      }
    }
    return result;
  }

  List<Event> eventsAtPoint(String lat, String lng) =>
      events.where((e) => e.lat == lat && e.lng == lng).toList();

  int currentIndexForPoint(String lat, String lng) =>
      _currentEventIndex['$lat,$lng'] ?? 0;

  Event? currentEventForPoint(String lat, String lng) {
    final evs = eventsAtPoint(lat, lng);
    if (evs.isEmpty) return null;
    return evs[currentIndexForPoint(lat, lng)];
  }

  bool isAdvancedPoint(String lat, String lng) =>
      eventsAtPoint(lat, lng).length > 1;

  Group? groupById(int id) {
    for (final g in groups) {
      if (g.id == id) return g;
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

  void navigatePoint(String lat, String lng, int direction) {
    final evs = eventsAtPoint(lat, lng);
    final total = evs.length;
    if (total == 0) return;
    final key = '$lat,$lng';
    final current = _currentEventIndex[key] ?? 0;
    _currentEventIndex[key] = (current + direction + total) % total;
    notifyListeners();
  }

  void _initData() {
    groups = [
      Group(id: 1, name: 'GROUP 1', color: const Color(0xFF8B5CF6), membersID: []),
      Group(id: 2, name: 'GROUP 2', color: const Color(0xFF06B6D4), membersID: []),
    ];

    final today = DateTime.now();

    events = [
      _event(1, 'Event 1', '1', '52.5', '13.4', today, 1, 4),
      _event(2, 'Event 2', '1', '55.7', '37.6', today, 2, 5),
      _event(3, 'Event 3', '2', '39.9', '32.9', today, 3, 7),
      _event(4, 'Event 4', '2', '51.2', '71.5', today, 0, 3),
      _event(5, 'Event 5', '1', '43.2', '76.9', today, 4, 7),
      _event(6, 'Event 6', '1', '55.0', '82.9', today, 5, 8),
      ..._buildAdvancedEvents(today),
    ];
  }

  static Event _event(int id, String title, String groupID, String lat,
      String lng, DateTime base, int startHour, int endHour) {
    return Event(
      id: id,
      title: title,
      description: '',
      tags: [],
      category: '',
      startdate: DateTime(base.year, base.month, base.day, startHour),
      enddate: DateTime(base.year, base.month, base.day, endHour),
      mediapath: '',
      commentsID: [],
      createdByID: '',
      groupID: groupID,
      lat: lat,
      lng: lng,
    );
  }

  static List<Event> _buildAdvancedEvents(DateTime base) {
    return List.generate(20, (i) {
      final startHour = (i * 1) % 20;
      final endHour = (startHour + 1 + (i % 3)).clamp(0, 24);
      return _event(
        100 + i,
        'Event ${i + 1}',
        i.isEven ? '1' : '2',
        '43.8',
        '87.6',
        base,
        startHour,
        endHour,
      );
    });
  }
}
