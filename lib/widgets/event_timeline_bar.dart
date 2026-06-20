import 'package:flutter/material.dart';
import '../utilities/app_colors.dart';

class EventTimelineBar extends StatelessWidget {
  const EventTimelineBar({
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
    final totalSpan = rangeEnd.difference(rangeStart).inMicroseconds;

    if (totalSpan <= 0) {
      return const SizedBox.shrink();
    }

    final clampedStart = eventStart.isBefore(rangeStart)
        ? rangeStart
        : eventStart;
    final clampedEnd = eventEnd.isAfter(rangeEnd) ? rangeEnd : eventEnd;

    if (clampedEnd.isBefore(clampedStart)) {
      return const SizedBox.shrink();
    }

    final startFraction =
        clampedStart.difference(rangeStart).inMicroseconds / totalSpan;
    final widthFraction =
        clampedEnd.difference(clampedStart).inMicroseconds / totalSpan;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final startX = (startFraction * totalWidth).clamp(0.0, totalWidth);
        final barWidth = (widthFraction * totalWidth).clamp(
          0.0,
          totalWidth - startX,
        );

        return ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Stack(
            children: [
              Container(
                width: totalWidth,
                height: double.infinity,
                color: AppColors.timelineBarBg,
              ),
              Positioned(
                left: startX,
                top: 0,
                bottom: 0,
                child: Container(width: barWidth, color: groupColor),
              ),
            ],
          ),
        );
      },
    );
  }
}
