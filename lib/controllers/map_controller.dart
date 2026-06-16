import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../data/database_helper.dart';
import '../models/models.dart';
import 'group_controller.dart';

class MapController extends ChangeNotifier {
  MapController(this._groupController) {
    _groupController.addListener(notifyListeners);
    _loadFromDatabase();
  }

  static const double maxZoom = 19.0;

  final fm.MapController flutterMapController = fm.MapController();
  final GroupController _groupController;

  List<Group> get groups => _groupController.groups;
  List<Event> events = [];

  final Map<String, int> _currentEventIndex = {};
  final Map<String, int> _clusterEventIndex = {};
  double _zoom = 3.2;

  double get zoom => _zoom;

  @override
  void dispose() {
    _groupController.removeListener(notifyListeners);
    super.dispose();
  }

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

  Future<void> _loadFromDatabase() async {
    final db = await DatabaseHelper.instance.database;
    final eventRows = await db.query('events');
    events = eventRows.map(Event.fromMap).toList();
    notifyListeners();
  }
}
