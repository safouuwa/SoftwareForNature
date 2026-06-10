import 'package:flutter/material.dart';
import 'status_panel_widget.dart';

class StandardMapMarker extends StatelessWidget {
  const StandardMapMarker({
    super.key,
    required this.eventName,
    required this.startMinutes,
    required this.endMinutes,
    required this.groupColor,
    this.onTap,
  });

  final String eventName;
  final int startMinutes;
  final int endMinutes;
  final Color groupColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        StatusPanelWidget(
          startMinutes: startMinutes,
          endMinutes: endMinutes,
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
