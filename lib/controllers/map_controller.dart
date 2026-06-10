import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

class MapController extends ChangeNotifier {
  MapController() {
    _initData();
  }

  static const double maxZoom = 19.0;


  final fm.MapController flutterMapController = fm.MapController();

  static const _group1 = 'group1';
  static const _group2 = 'group2';

  final List<Map<String, String>> groups = const [
    {'id': _group1, 'name': 'GROUP 1', 'color': '0xFF8B5CF6'},
    {'id': _group2, 'name': 'GROUP 2', 'color': '0xFF06B6D4'},
  ];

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
