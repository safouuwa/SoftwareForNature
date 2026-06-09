import 'dart:math' show log;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../controllers/map_controller.dart';
import '../widgets/advanced_map_marker.dart';
import '../widgets/map_group_legend.dart';
import '../widgets/standard_map_marker.dart';

class MapView extends StatelessWidget {
  const MapView({super.key});

  @override
  Widget build(BuildContext context) {
    // context.read: MapView itself must NOT rebuild on every zoom event.
    // Clustering updates are handled by Consumer<MapController> inside
    // FlutterMap.children so only the MarkerLayer rebuilds, not FlutterMap.
    // This prevents new MapOptions objects from being created mid-gesture,
    // which is what triggered the camera-constraint assertion.
    final controller = context.read<MapController>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 36),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minZoom =
                      (log(constraints.maxWidth / 256) / log(2))
                          .clamp(2.0, 5.0);

                  return Stack(
                    children: [
                      fm.FlutterMap(
                        mapController: controller.flutterMapController,
                        options: fm.MapOptions(
                          minZoom: minZoom,
                          maxZoom: MapController.maxZoom,
                          initialCenter: const LatLng(50.0, 65.0),
                          initialZoom: 3.2,
                          cameraConstraint: fm.CameraConstraint.contain(
                            bounds: fm.LatLngBounds(
                              const LatLng(-85.06, -180),
                              const LatLng(85.06, 180),
                            ),
                          ),
                          onMapEvent: (event) =>
                              controller.onZoomChanged(event.camera.zoom),
                        ),
                        children: [
                          fm.TileLayer(
                            urlTemplate:
                                'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                            subdomains: const ['a', 'b', 'c', 'd'],
                            userAgentPackageName:
                                'com.example.softwarefornature',
                          ),
                          // Consumer re-builds only the MarkerLayer on zoom
                          // changes (for clustering), leaving FlutterMap and
                          // its options untouched.
                          Consumer<MapController>(
                            builder: (context, ctrl, _) => fm.MarkerLayer(
                              markers: _buildMarkers(ctrl),
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ZoomButton(
                              icon: Icons.add,
                              onTap: () => controller.flutterMapController.move(
                                controller.flutterMapController.camera.center,
                                controller.flutterMapController.camera.zoom + 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _ZoomButton(
                              icon: Icons.remove,
                              onTap: () => controller.flutterMapController.move(
                                controller.flutterMapController.camera.center,
                                controller.flutterMapController.camera.zoom - 1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            MapGroupLegend(groups: controller.groups),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<fm.Marker> _buildMarkers(MapController controller) {
    final clusters = _computeClusters(
        controller.locations, controller.flutterMapController);

    return clusters.map((cluster) {
      return cluster.length == 1
          ? _buildSingleMarker(cluster.first, controller)
          : _buildClusterMarker(cluster, controller);
    }).toList();
  }

  fm.Marker _buildSingleMarker(
      Map<String, String> location, MapController controller) {
    final id = location['id']!;
    final point = LatLng(
        double.parse(location['lat']!), double.parse(location['lng']!));
    final event = controller.currentEventForLocation(id);
    final group = controller.groupById(event['groupId'] ?? '');
    final groupColor =
        group != null ? Color(int.parse(group['color']!)) : Colors.grey;

    if (controller.isAdvanced(id)) {
      return fm.Marker(
        point: point,
        width: 160,
        height: 106,
        alignment: const Alignment(0, 0.58),
        child: AdvancedMapMarker(
          eventName: event['name'] ?? '',
          startMinutes: int.parse(event['startMinutes'] ?? '0'),
          endMinutes: int.parse(event['endMinutes'] ?? '0'),
          groupColor: groupColor,
          currentIndex: controller.currentIndexForLocation(id),
          totalEvents: controller.eventsForLocation(id).length,
          onNavigate: (dir) => controller.navigateMarker(id, dir),
          onTap: () => controller.zoomToLocation(point),
        ),
      );
    }

    return fm.Marker(
      point: point,
      width: 160,
      height: 78,
      alignment: const Alignment(0, 0.45),
      child: StandardMapMarker(
        eventName: event['name'] ?? '',
        startMinutes: int.parse(event['startMinutes'] ?? '0'),
        endMinutes: int.parse(event['endMinutes'] ?? '0'),
        groupColor: groupColor,
        onTap: () => controller.zoomToLocation(point),
      ),
    );
  }

  fm.Marker _buildClusterMarker(
      List<Map<String, String>> cluster, MapController controller) {
    final key = _clusterKey(cluster);
    final allEvents = cluster
        .expand((l) => controller.eventsForLocation(l['id']!))
        .toList()
      ..sort((a, b) => int.parse(a['startMinutes']!)
          .compareTo(int.parse(b['startMinutes']!)));
    final index = controller.clusterEventIndex(key);
    final event = allEvents.isEmpty ? const <String, String>{} : allEvents[index];
    final group = controller.groupById(event['groupId'] ?? '');
    final groupColor =
        group != null ? Color(int.parse(group['color']!)) : Colors.grey;

    final centerLat = cluster
            .map((l) => double.parse(l['lat']!))
            .reduce((a, b) => a + b) /
        cluster.length;
    final centerLng = cluster
            .map((l) => double.parse(l['lng']!))
            .reduce((a, b) => a + b) /
        cluster.length;
    final centerPoint = LatLng(centerLat, centerLng);

    return fm.Marker(
      point: centerPoint,
      width: 160,
      height: 106,
      alignment: const Alignment(0, 0.58),
      child: AdvancedMapMarker(
        eventName: event['name'] ?? '',
        startMinutes: int.parse(event['startMinutes'] ?? '0'),
        endMinutes: int.parse(event['endMinutes'] ?? '0'),
        groupColor: groupColor,
        currentIndex: index,
        totalEvents: allEvents.length,
        onNavigate: (dir) =>
            controller.navigateCluster(key, allEvents.length, dir),
        onTap: () => controller.zoomInBy(2, centerPoint),
      ),
    );
  }
}

List<List<Map<String, String>>> _computeClusters(
    List<Map<String, String>> locations, fm.MapController mapController) {
  final n = locations.length;
  if (n == 0) return [];

  List<({double x, double y})?> points;
  try {
    points = List.generate(n, (i) {
      final p = mapController.camera.latLngToScreenPoint(
        LatLng(double.parse(locations[i]['lat']!),
            double.parse(locations[i]['lng']!)),
      );
      return (x: p.x, y: p.y);
    });
  } catch (_) {
    return locations.map((l) => [l]).toList();
  }

  final parent = List.generate(n, (i) => i);

  int find(int i) {
    while (parent[i] != i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  }

  for (int i = 0; i < n; i++) {
    if (points[i] == null) continue;
    for (int j = i + 1; j < n; j++) {
      if (points[j] == null) continue;
      final dx = (points[i]!.x - points[j]!.x).abs();
      final dy = (points[i]!.y - points[j]!.y).abs();
      if (dx < 160 && dy < 80) parent[find(i)] = find(j);
    }
  }

  final groups = <int, List<Map<String, String>>>{};
  for (int i = 0; i < n; i++) {
    groups.putIfAbsent(find(i), () => []).add(locations[i]);
  }

  return groups.values.toList();
}

String _clusterKey(List<Map<String, String>> cluster) {
  return (cluster.map((l) => l['id']!).toList()..sort()).join(',');
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFCBD5E1)),
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF475569), size: 18),
      ),
    );
  }
}
