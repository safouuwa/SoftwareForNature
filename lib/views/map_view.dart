import 'dart:math' show log;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../controllers/map_controller.dart';
import '../models/models.dart';
import '../utilities/utilities.dart';
import '../widgets/advanced_map_marker.dart';
import '../widgets/event_side_sheet.dart';
import '../widgets/group_side_sheet.dart';
import '../widgets/map_group_legend.dart';
import '../widgets/standard_map_marker.dart';

// A unique map point with all its events.
typedef _LocPoint = ({String lat, String lng});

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
                            urlTemplate: MapConfig.tileUrl,
                            subdomains: MapConfig.tileSubdomains,
                            userAgentPackageName:
                                MapConfig.userAgentPackageName,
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
                        top: 12,
                        right: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            _ManageEventsButton(),
                            SizedBox(width: 8),
                            _ManageGroupsButton(),
                          ],
                        ),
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
    final clusters =
        _computeClusters(controller.locationPoints, controller.flutterMapController);

    return clusters.map((cluster) {
      return cluster.length == 1
          ? _buildSingleMarker(cluster.first, controller)
          : _buildClusterMarker(cluster, controller);
    }).toList();
  }

  fm.Marker _buildSingleMarker(_LocPoint loc, MapController controller) {
    final point = LatLng(double.parse(loc.lat), double.parse(loc.lng));
    final event = controller.currentEventForPoint(loc.lat, loc.lng);
    final group = event != null
        ? controller.groupById(event.groupId)
        : null;
    final groupColor = group?.color ?? Colors.grey;

    if (controller.isAdvancedPoint(loc.lat, loc.lng)) {
      return fm.Marker(
        point: point,
        width: 160,
        height: 106,
        alignment: const Alignment(0, 0.58),
        child: AdvancedMapMarker(
          eventName: event?.title ?? '',
          startMinutes: _startMinutes(event),
          endMinutes: _endMinutes(event),
          groupColor: groupColor,
          currentIndex: controller.currentIndexForPoint(loc.lat, loc.lng),
          totalEvents: controller.eventsAtPoint(loc.lat, loc.lng).length,
          onNavigate: (dir) => controller.navigatePoint(loc.lat, loc.lng, dir),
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
        eventName: event?.title ?? '',
        startMinutes: _startMinutes(event),
        endMinutes: _endMinutes(event),
        groupColor: groupColor,
        onTap: () => controller.zoomToLocation(point),
      ),
    );
  }

  fm.Marker _buildClusterMarker(
      List<_LocPoint> cluster, MapController controller) {
    final key = _clusterKey(cluster);
    final allEvents = cluster
        .expand((loc) => controller.eventsAtPoint(loc.lat, loc.lng))
        .toList()
      ..sort((a, b) => a.startdate.compareTo(b.startdate));
    final index = controller.clusterEventIndex(key);
    final event = allEvents.isEmpty ? null : allEvents[index];
    final group = event != null
        ? controller.groupById(event.groupId)
        : null;
    final groupColor = group?.color ?? Colors.grey;

    final centerLat = cluster
            .map((l) => double.parse(l.lat))
            .reduce((a, b) => a + b) /
        cluster.length;
    final centerLng = cluster
            .map((l) => double.parse(l.lng))
            .reduce((a, b) => a + b) /
        cluster.length;
    final centerPoint = LatLng(centerLat, centerLng);

    return fm.Marker(
      point: centerPoint,
      width: 160,
      height: 106,
      alignment: const Alignment(0, 0.58),
      child: AdvancedMapMarker(
        eventName: event?.title ?? '',
        startMinutes: _startMinutes(event),
        endMinutes: _endMinutes(event),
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

int _startMinutes(Event? e) =>
    e == null ? 0 : e.startdate.hour * 60 + e.startdate.minute;

int _endMinutes(Event? e) =>
    e == null ? 0 : e.enddate.hour * 60 + e.enddate.minute;

List<List<_LocPoint>> _computeClusters(
    List<_LocPoint> points, fm.MapController mapController) {
  final n = points.length;
  if (n == 0) return [];

  List<({double x, double y})?> screenPoints;
  try {
    screenPoints = List.generate(n, (i) {
      final p = mapController.camera.latLngToScreenPoint(
        LatLng(double.parse(points[i].lat), double.parse(points[i].lng)),
      );
      return (x: p.x, y: p.y);
    });
  } catch (_) {
    return points.map((p) => [p]).toList();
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
    if (screenPoints[i] == null) continue;
    for (int j = i + 1; j < n; j++) {
      if (screenPoints[j] == null) continue;
      final dx = (screenPoints[i]!.x - screenPoints[j]!.x).abs();
      final dy = (screenPoints[i]!.y - screenPoints[j]!.y).abs();
      if (dx < 160 && dy < 80) parent[find(i)] = find(j);
    }
  }

  final groups = <int, List<_LocPoint>>{};
  for (int i = 0; i < n; i++) {
    groups.putIfAbsent(find(i), () => []).add(points[i]);
  }

  return groups.values.toList();
}

String _clusterKey(List<_LocPoint> cluster) {
  return (cluster.map((p) => '${p.lat},${p.lng}').toList()..sort()).join('|');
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

class _ManageGroupsButton extends StatelessWidget {
  const _ManageGroupsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.group_outlined,
      label: 'Groups',
      onTap: () => showGroupSideSheet(context),
    );
  }
}

class _ManageEventsButton extends StatelessWidget {
  const _ManageEventsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.add_location_alt_outlined,
      label: 'Create Event',
      onTap: () => showEventSideSheet(context),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFCBD5E1)),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: const Color(0xFF8B5CF6)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
