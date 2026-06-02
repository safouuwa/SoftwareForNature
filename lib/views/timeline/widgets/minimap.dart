import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';

class TimelineMinimap extends StatelessWidget {
  const TimelineMinimap({
    required this.controller,
    required this.height,
  });

  final TimelineController controller;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewportLeft = controller.positionForRangeIn(
          controller.currentTimeView.start,
          controller.baseTimeView,
          width,
        );
        final viewportWidth = controller.widthForRangeIn(
          controller.currentTimeView.start,
          controller.currentTimeView.end,
          controller.baseTimeView,
          width,
        );

        return SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _MinimapEvents(controller: controller),
                ),
                _MinimapViewport(
                  controller: controller,
                  left: viewportLeft,
                  width: viewportWidth,
                  totalWidth: width,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MinimapEvents extends StatelessWidget {
  const _MinimapEvents({required this.controller});

  final TimelineController controller;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MinimapEventsPainter(
        events: controller.events,
        categories: controller.categories,
        viewRange: controller.baseTimeView,
        controller: controller,
      ),
    );
  }
}

class _MinimapEventsPainter extends CustomPainter {
  _MinimapEventsPainter({
    required this.events,
    required this.categories,
    required this.viewRange,
    required this.controller,
  });

  final List<Map<String, String>> events;
  final List<String> categories;
  final DateTimeRange viewRange;
  final TimelineController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.blueAccent.withValues(alpha: 0.35); //color will be changed when the events have dynamic colors
    final totalMs =
      viewRange.duration.inMilliseconds.toDouble().clamp(1, double.infinity);
    final rowCount = math.max(1, categories.length);
    final rowHeight = size.height / rowCount;

    for (final event in events) {
      final startRaw = event['StartDate'];
      final endRaw = event['EndDate'];
      final category = event['Category'];

      if (startRaw == null || endRaw == null || category == null) {
        continue;
      }

      final rowIndex = categories.indexOf(category);
      if (rowIndex == -1) {
        continue;
      }

      final start = DateTime.parse(startRaw);
      final end = DateTime.parse(endRaw);
        final clampedStart =
          start.isBefore(viewRange.start) ? viewRange.start : start;
        final clampedEnd = end.isAfter(viewRange.end) ? viewRange.end : end;

        if (!clampedEnd.isAfter(viewRange.start) ||
          !clampedStart.isBefore(viewRange.end)) {
        continue;
      }

      final startMs =
          clampedStart.difference(viewRange.start).inMilliseconds.toDouble();
      final endMs =
          clampedEnd.difference(viewRange.start).inMilliseconds.toDouble();
      final left = (startMs / totalMs) * size.width;
      final right = (endMs / totalMs) * size.width;
      final top = rowIndex * rowHeight + rowHeight * 0.2;
      final rect = Rect.fromLTWH(
        left,
        top,
        math.max(2, right - left),
        rowHeight * 0.6,
      );

      paint..color = controller.getGroupForEvent(event)?['Color'] == 'blue'
          ? Colors.blueAccent.withValues(alpha: 0.35)
          : controller.getGroupForEvent(event)?['Color'] == 'green'
              ? Colors.greenAccent.withValues(alpha: 0.35)
              : Colors.redAccent.withValues(alpha: 0.35);

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MinimapEventsPainter oldDelegate) {
    return oldDelegate.events != events ||
        oldDelegate.categories != categories ||
        oldDelegate.viewRange != viewRange;
  }
}

class _MinimapViewport extends StatelessWidget {
  const _MinimapViewport({
    required this.controller,
    required this.left,
    required this.width,
    required this.totalWidth,
  });

  final TimelineController controller;
  final double left;
  final double width;
  final double totalWidth;

  static const double _handleWidth = 16;
  static const double _minWidth = 24;

  void _updateRange(double nextLeft, double nextWidth) {
    final clampedLeft =
      nextLeft.clamp(0, totalWidth - _minWidth).toDouble();
    final clampedWidth = nextWidth
        .clamp(_minWidth, totalWidth - clampedLeft)
        .toDouble();
    final range = controller.rangeFromPixelsIn(
      leftPx: clampedLeft,
      widthPx: clampedWidth,
      totalWidth: totalWidth,
      range: controller.baseTimeView,
    );

    controller.updateCurrentTimeView(range);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: 6,
      bottom: 6,
      width: width,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                _updateRange(left + details.delta.dx, width);
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.redAccent, width: 1.5),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: _handleWidth,
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                final nextLeft = left + details.delta.dx;
                final nextWidth = width - details.delta.dx;
                _updateRange(nextLeft, nextWidth);
              },
              child: const _HandleGrip(),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: _handleWidth,
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                final nextWidth = width + details.delta.dx;
                _updateRange(left, nextWidth);
              },
              child: const _HandleGrip(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HandleGrip extends StatelessWidget {
  const _HandleGrip();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 6,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}