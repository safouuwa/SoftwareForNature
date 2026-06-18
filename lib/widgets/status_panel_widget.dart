import 'package:flutter/material.dart';
import '../utilities/app_colors.dart';
import 'event_timeline_bar.dart';

class StatusPanelWidget extends StatelessWidget {
  const StatusPanelWidget({
    super.key,
    required this.eventStart,
    required this.eventEnd,
    required this.rangeStart,
    required this.rangeEnd,
    required this.groupColor,
  });

  final DateTime eventStart;
  final DateTime eventEnd;
  final DateTime rangeStart;
  final DateTime rangeEnd;
  final Color groupColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 28,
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
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
      child: EventTimelineBar(
        eventStart: eventStart,
        eventEnd: eventEnd,
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
        groupColor: groupColor,
      ),
    );
  }
}
