import 'package:flutter/material.dart';
import '../utilities/app_colors.dart';
import 'status_panel_widget.dart';

class AdvancedMapMarker extends StatelessWidget {
  const AdvancedMapMarker({
    super.key,
    required this.eventName,
    required this.eventStart,
    required this.eventEnd,
    required this.rangeStart,
    required this.rangeEnd,
    required this.groupColor,
    required this.currentIndex,
    required this.totalEvents,
    required this.onNavigate,
    this.onTap,
  });

  final String eventName;
  final DateTime eventStart;
  final DateTime eventEnd;
  final DateTime rangeStart;
  final DateTime rangeEnd;
  final Color groupColor;
  final int currentIndex;
  final int totalEvents;
  final void Function(int direction) onNavigate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.panelBackground,
              border: Border.all(color: AppColors.panelBorder, width: 1),
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => onNavigate(-1),
                  child: const Icon(
                    Icons.chevron_left,
                    color: Color(0xFF334155),
                    size: 16,
                  ),
                ),
                Text(
                  '${currentIndex + 1}/$totalEvents',
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 10,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => onNavigate(1),
                  child: const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF334155),
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          StatusPanelWidget(
            eventStart: eventStart,
            eventEnd: eventEnd,
            rangeStart: rangeStart,
            rangeEnd: rangeEnd,
            groupColor: groupColor,
          ),
          const SizedBox(height: 2),
          const Icon(Icons.location_on, color: Colors.red, size: 26),
          Text(
            eventName,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 9,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.white,
                  offset: Offset(1, 1),
                  blurRadius: 3,
                ),
                Shadow(
                  color: Colors.white,
                  offset: Offset(-1, -1),
                  blurRadius: 3,
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
