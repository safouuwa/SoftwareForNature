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
    final controller = context.watch<MapController>();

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
              child: Stack(
                children: [
                  fm.FlutterMap(
                    mapController: controller.flutterMapController,
                    options: const fm.MapOptions(
                      initialCenter: LatLng(50.0, 65.0),
                      initialZoom: 3.2,
                    ),
                    children: [
                      fm.TileLayer(
                        urlTemplate:
                            'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c', 'd'],
                        userAgentPackageName: 'com.example.softwarefornature',
                      ),
                      fm.MarkerLayer(
                        markers: controller.locations
                            .map((l) => _buildMarker(l, controller))
                            .toList(),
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
              ),
            ),
          ),
        ),
      ),
    );
  }

  fm.Marker _buildMarker(Map<String, String> location, MapController controller) {
    final id = location['id']!;
    final event = controller.currentEventForLocation(id);
    final group = controller.groupById(event['groupId'] ?? '');
    final groupColor =
        group != null ? Color(int.parse(group['color']!)) : Colors.grey;

    if (controller.isAdvanced(id)) {
      return fm.Marker(
        point: LatLng(
          double.parse(location['lat']!),
          double.parse(location['lng']!),
        ),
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
        ),
      );
    }

    return fm.Marker(
      point: LatLng(
        double.parse(location['lat']!),
        double.parse(location['lng']!),
      ),
      width: 160,
      height: 78,
      alignment: const Alignment(0, 0.45),
      child: StandardMapMarker(
        eventName: event['name'] ?? '',
        startMinutes: int.parse(event['startMinutes'] ?? '0'),
        endMinutes: int.parse(event['endMinutes'] ?? '0'),
        groupColor: groupColor,
      ),
    );
  }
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
