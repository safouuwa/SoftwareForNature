import 'package:flutter/material.dart';
import '../utilities/app_colors.dart';

class EventTimelineBar extends StatelessWidget {
  const EventTimelineBar({
    super.key,
    required this.startMinutes,
    required this.endMinutes,
    required this.groupColor,
  });

  final int startMinutes;
  final int endMinutes;
  final Color groupColor;

  static const int _totalMinutes = 1440;

  @override
  Widget build(BuildContext context) {
    final startFraction = startMinutes / _totalMinutes;
    final endFraction = (endMinutes / _totalMinutes).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final startX = startFraction * totalWidth;
        final barWidth = ((endFraction - startFraction) * totalWidth)
            .clamp(2.0, totalWidth);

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
