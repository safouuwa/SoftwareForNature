import 'dart:math' show log;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../controllers/controllers.dart';
import '../utilities/utilities.dart';
import '../widgets/advanced_map_marker.dart';
import '../widgets/event_side_sheet.dart';
import '../widgets/group_side_sheet.dart';
import '../widgets/map_group_legend.dart';
import '../widgets/standard_map_marker.dart';

class MapView extends StatefulWidget {
  const MapView({super.key, required this.mainController});

  final MainController mainController;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  double _minZoom = 2.0;
  double _lastKnownDimension = 0;

  // Defer minZoom updates to after the frame so flutter_map never receives
  // new MapOptions while the camera violates the new constraints.
  //
  // minZoom is derived from the LARGER of width/height: the world is square
  // (256 * 2^zoom px on both axes) and CameraConstraint.contain spans nearly
  // the full Mercator range on both axes, so the binding dimension can be
  // either one. Using only width let a tall (e.g. fullscreen) viewport exceed
  // the world's height, forcing contain to shift the camera and tripping the
  // `constrain(camera) == camera` assertion in flutter_map.
  //
  // The +0.25 is a safety margin: log2(dimension / 256) is the EXACT zoom at
  // which the world is the same pixel size as the viewport. At that boundary
  // CameraConstraint.contain has zero slack, so floating-point rounding makes
  // constrain() shift the camera by a sub-pixel and the (exact-equality)
  // assertion in flutter_map fails. The margin makes the world strictly larger
  // than the viewport so contain is a true no-op and the assertion holds.
  void _scheduleMinZoomUpdate(double width, double height) {
    final dimension = width > height ? width : height;
    if (dimension == _lastKnownDimension) return;
    _lastKnownDimension = dimension;
    final newMinZoom = (log(dimension / 256) / log(2) + 0.25).clamp(2.0, 6.0);
    if ((newMinZoom - _minZoom).abs() <= 0.01) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Clamp camera zoom to the new minimum before updating options so the
      // constraint assertion in flutter_map is satisfied on the next rebuild.
      try {
        final controller = widget.mainController.flutterMapController;
        if (controller.camera.zoom < newMinZoom) {
          // Forced zoom-out (e.g. the viewport grew on fullscreen): at the new
          // minimum the whole world barely fits, so the valid range for the
          // camera center collapses to a tiny window. Re-center on the middle
          // of the constraint bounds — LatLng(0, 0) projects to the exact
          // midpoint of that window, so it sits strictly inside the range and
          // ContainCamera.constrain() is a true no-op. Moving to the current
          // center instead lands the camera on the window's edge, where the
          // unproject/project round-trip rounds back outside and trips
          // flutter_map's `constrain(camera) == camera` assertion.
          controller.move(const LatLng(0, 0), newMinZoom);
        }
      } catch (_) {}
      setState(() => _minZoom = newMinZoom);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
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
              _scheduleMinZoomUpdate(
                constraints.maxWidth,
                constraints.maxHeight,
              );

              return Stack(
                children: [
                  fm.FlutterMap(
                    mapController: widget.mainController.flutterMapController,
                    options: fm.MapOptions(
                      minZoom: _minZoom,
                      maxZoom: MainController.maxZoom,
                      initialCenter: const LatLng(50.0, 65.0),
                      initialZoom: 2.3,
                      initialCameraFit: CameraFit.insideBounds(
                        bounds: fm.LatLngBounds(
                          const LatLng(-45.06, -140),
                          const LatLng(45.06, 140),
                        ),
                      ),
                      cameraConstraint: fm.CameraConstraint.contain(
                        bounds: fm.LatLngBounds(
                          const LatLng(-85.06, -180),
                          const LatLng(85.06, 180),
                        ),
                      ),
                      onMapEvent: (event) => widget.mainController
                          .onZoomChanged(event.camera.zoom),
                    ),
                    children: [
                      fm.TileLayer(
                        urlTemplate:
                            'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c', 'd'],
                        userAgentPackageName: 'com.example.softwarefornature',
                      ),
                      Consumer<MainController>(
                        builder: (context, ctrl, _) =>
                            fm.MarkerLayer(markers: _buildMarkers(ctrl)),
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
                          onTap: () =>
                              widget.mainController.flutterMapController.move(
                                widget
                                    .mainController
                                    .flutterMapController
                                    .camera
                                    .center,
                                widget
                                        .mainController
                                        .flutterMapController
                                        .camera
                                        .zoom +
                                    1,
                              ),
                        ),
                        const SizedBox(height: 4),
                        _ZoomButton(
                          icon: Icons.remove,
                          onTap: () =>
                              widget.mainController.flutterMapController.move(
                                widget
                                    .mainController
                                    .flutterMapController
                                    .camera
                                    .center,
                                widget
                                        .mainController
                                        .flutterMapController
                                        .camera
                                        .zoom -
                                    1,
                              ),
                        ),
                        const SizedBox(height: 12),
                        MapGroupLegend(groups: widget.mainController.groups),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<fm.Marker> _buildMarkers(MainController controller) {
    final clusters = _computeClusters(
      controller
          .currentEventsInView()
          .where((e) => e['lat'] != null && e['lng'] != null)
          .toList(),
      controller.flutterMapController,
    );

    return clusters.map((cluster) {
      return cluster.length == 1
          ? _buildSingleMarker(cluster.first, controller)
          : _buildClusterMarker(cluster, controller);
    }).toList();
  }

  fm.Marker _buildSingleMarker(
    Map<String, String> location,
    MainController controller,
  ) {
    final point = LatLng(
      double.parse(location['lat']!),
      double.parse(location['lng']!),
    );
    final event = controller.currentEventForLocation(point);
    final group = controller.getGroupForEvent(event);
    final groupColor = group != null
        ? Color(int.parse(group['Color']!))
        : Colors.grey;

    if (controller.isAdvanced(point)) {
      return fm.Marker(
        point: point,
        width: 160,
        height: 106,
        alignment: const Alignment(0, 0.58),
        child: AdvancedMapMarker(
          eventName: event['Name'] ?? '',
          eventStart: DateTime.parse(event["StartDate"]!),
          eventEnd: DateTime.parse(event["EndDate"]!),
          rangeStart: controller.baseTimeView.start,
          rangeEnd: controller.baseTimeView.end,
          groupColor: groupColor,
          currentIndex: controller.currentIndexForLocation(point.toString()),
          totalEvents: controller.eventsForLocation(point).length,
          onNavigate: (dir) => controller.navigateMarker(point, dir),
          onTap: () => {
            controller.zoomToLocation(point),
            controller.markHighlightedEvent(event),
          },
        ),
      );
    }

    return fm.Marker(
      point: point,
      width: 160,
      height: 78,
      alignment: const Alignment(0, 0.45),
      child: StandardMapMarker(
        eventName: event['Name'] ?? '',
        eventStart: DateTime.parse(event["StartDate"]!),
        eventEnd: DateTime.parse(event["EndDate"]!),
        rangeStart: controller.baseTimeView.start,
        rangeEnd: controller.baseTimeView.end,
        groupColor: groupColor,
        onTap: () => {
          controller.zoomToLocation(point),
          controller.markHighlightedEvent(event),
        },
      ),
    );
  }

  fm.Marker _buildClusterMarker(
    List<Map<String, String>> cluster,
    MainController controller,
  ) {
    final key = _clusterKey(cluster);
    var allRawEvents =
        cluster
            .expand(
              (l) => controller.eventsForLocation(
                LatLng(double.parse(l['lat']!), double.parse(l['lng']!)),
              ),
            )
            .toList()
          ..sort(
            (a, b) => DateTime.parse(
              a['StartDate']!,
            ).compareTo(DateTime.parse(b['StartDate']!)),
          );
    if (allRawEvents.isEmpty) {
      return fm.Marker(
        point: LatLng(0, 0),
        width: 0,
        height: 0,
        child: const SizedBox.shrink(),
      );
    }
    // Swap later to check ID instead of name, but for now, remove duplicates by name to avoid duplicate markers in the cluster.
    List<Map<String, String>> allEvents = [];
    for (final e in allRawEvents) {
      if (allEvents.where((event) => event['Name'] == e['Name']).isEmpty) {
        allEvents.add(e);
      }
    }
    final index = controller.clusterEventIndex(key);
    final event = allEvents.isEmpty
        ? const <String, String>{}
        : allEvents[index];
    final group = controller.getGroupForEvent(event);
    final groupColor = group != null
        ? Color(int.parse(group['Color']!))
        : Colors.grey;

    final centerLat =
        cluster.map((l) => double.parse(l['lat']!)).reduce((a, b) => a + b) /
        cluster.length;
    final centerLng =
        cluster.map((l) => double.parse(l['lng']!)).reduce((a, b) => a + b) /
        cluster.length;
    final centerPoint = LatLng(centerLat, centerLng);

    return fm.Marker(
      point: centerPoint,
      width: 160,
      height: 106,
      alignment: const Alignment(0, 0.58),
      child: AdvancedMapMarker(
        eventName: event['Name'] ?? '',
        eventStart: DateTime.parse(event["StartDate"]!),
        eventEnd: DateTime.parse(event["EndDate"]!),
        rangeStart: controller.baseTimeView.start,
        rangeEnd: controller.baseTimeView.end,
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
  List<Map<String, String>> locations,
  fm.MapController mapController,
) {
  final n = locations.length;
  if (n == 0) return [];

  List<({double x, double y})?> points;
  try {
    points = List.generate(n, (i) {
      final p = mapController.camera.latLngToScreenPoint(
        LatLng(
          double.parse(locations[i]['lat']!),
          double.parse(locations[i]['lng']!),
        ),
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
  return (cluster.map((l) => '${l['lat']},${l['lng']}').toList()..sort()).join(
    '|',
  );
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
