import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';

class TimelineMinimap extends StatefulWidget {
  const TimelineMinimap({
    required this.controller,
    required this.height,
    this.verticalController,
  });

  final MainController controller;
  final double height;
  final ScrollController? verticalController;

  @override
  State<TimelineMinimap> createState() => _TimelineMinimapState();
}

class _TimelineMinimapState extends State<TimelineMinimap> {
  @override
  void initState() {
    super.initState();
    widget.verticalController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant TimelineMinimap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.verticalController != widget.verticalController) {
      oldWidget.verticalController?.removeListener(_onScroll);
      widget.verticalController?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.verticalController?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewportLeft = widget.controller.positionForRangeIn(
          widget.controller.currentTimeView.start,
          widget.controller.baseTimeView,
          width,
        );
        final viewportWidth = widget.controller.widthForRangeIn(
          widget.controller.currentTimeView.start,
          widget.controller.currentTimeView.end,
          widget.controller.baseTimeView,
          width,
        );

        var verticalTopFraction = 0.0;
        var verticalHeightFraction = 1.0;
        final scroll = widget.verticalController;
        if (scroll != null &&
            scroll.hasClients &&
            scroll.position.hasContentDimensions) {
          final position = scroll.position;
          final totalContent =
              position.maxScrollExtent + position.viewportDimension;
          if (totalContent > 0) {
            verticalHeightFraction = (position.viewportDimension / totalContent)
                .clamp(0.0, 1.0);
            verticalTopFraction = (position.pixels / totalContent).clamp(
              0.0,
              1.0,
            );
          }
        }

        return SizedBox(
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _MinimapEvents(controller: widget.controller),
                ),
                _MinimapViewport(
                  controller: widget.controller,
                  verticalController: widget.verticalController,
                  left: viewportLeft,
                  width: viewportWidth,
                  totalWidth: width,
                  totalHeight: widget.height,
                  verticalTopFraction: verticalTopFraction,
                  verticalHeightFraction: verticalHeightFraction,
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

  final MainController controller;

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
  final MainController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blueAccent.withValues(
        alpha: 0.35,
      ); //color will be changed when the events have dynamic colors
    final totalMs = viewRange.duration.inMilliseconds.toDouble().clamp(
      1,
      double.infinity,
    );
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
      final clampedStart = start.isBefore(viewRange.start)
          ? viewRange.start
          : start;
      final clampedEnd = end.isAfter(viewRange.end) ? viewRange.end : end;

      if (!clampedEnd.isAfter(viewRange.start) ||
          !clampedStart.isBefore(viewRange.end)) {
        continue;
      }

      final startMs = clampedStart
          .difference(viewRange.start)
          .inMilliseconds
          .toDouble();
      final endMs = clampedEnd
          .difference(viewRange.start)
          .inMilliseconds
          .toDouble();
      final left = (startMs / totalMs) * size.width;
      final right = (endMs / totalMs) * size.width;
      final top = rowIndex * rowHeight + rowHeight * 0.2;
      final rect = Rect.fromLTWH(
        left,
        top,
        math.max(2, right - left),
        rowHeight * 0.6,
      );

      paint.color = controller.getGroupForEvent(event)?['Color'] != null
          ? Color(
              int.parse(controller.getGroupForEvent(event)!['Color']!),
            ).withValues(alpha: 0.35)
          : Colors.blueAccent.withValues(alpha: 0.35);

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
    required this.verticalController,
    required this.left,
    required this.width,
    required this.totalWidth,
    required this.totalHeight,
    required this.verticalTopFraction,
    required this.verticalHeightFraction,
  });

  final MainController controller;
  final ScrollController? verticalController;
  final double left;
  final double width;
  final double totalWidth;
  final double totalHeight;
  final double verticalTopFraction;
  final double verticalHeightFraction;

  static const double _handleWidth = 16;
  static const double _minWidth = 24;

  double get liveLeft => controller.positionForRangeIn(
    controller.currentTimeView.start,
    controller.baseTimeView,
    totalWidth,
  );

  double get liveWidth => controller.widthForRangeIn(
    controller.currentTimeView.start,
    controller.currentTimeView.end,
    controller.baseTimeView,
    totalWidth,
  );

  void _updateRange(double nextLeft, double nextWidth) {
    final clampedLeft = nextLeft.clamp(0, totalWidth - _minWidth).toDouble();
    final clampedWidth = nextWidth
        .clamp(_minWidth, totalWidth - clampedLeft)
        .toDouble();
    final range = controller.rangeFromPixelsIn(
      leftPx: clampedLeft,
      widthPx: clampedWidth,
      totalWidth: totalWidth,
      range: controller.baseTimeView,
    );

    controller.updateCurrentTimeView(range, throttle: true);
  }

  void _updateVertical(double deltaY) {
    final scroll = verticalController;
    if (scroll == null ||
        !scroll.hasClients ||
        !scroll.position.hasContentDimensions) {
      return;
    }

    final totalContent =
        scroll.position.maxScrollExtent + scroll.position.viewportDimension;
    if (totalContent <= 0 || totalHeight <= 0) {
      return;
    }

    final scrollDelta = (deltaY / totalHeight) * totalContent;
    final nextOffset = (scroll.position.pixels + scrollDelta).clamp(
      scroll.position.minScrollExtent,
      scroll.position.maxScrollExtent,
    );
    scroll.jumpTo(nextOffset);
  }

  @override
  Widget build(BuildContext context) {
    final zoneTop = (verticalTopFraction * totalHeight).clamp(0.0, totalHeight);
    final rawHeight = verticalHeightFraction * totalHeight;
    double zoneHeight = rawHeight.clamp(
      0.0,
      math.max(0.0, totalHeight - zoneTop),
    );

    return Positioned(
      left: left,
      top: zoneTop,
      height: zoneHeight,
      width: width,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                _updateRange(liveLeft + details.delta.dx, liveWidth);
              },
              onHorizontalDragEnd: (_) => controller.flushCurrentTimeView(),
              onVerticalDragUpdate: (details) {
                _updateVertical(details.delta.dy);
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
                _updateRange(
                  liveLeft + details.delta.dx,
                  liveWidth - details.delta.dx,
                );
              },
              onHorizontalDragEnd: (_) => controller.flushCurrentTimeView(),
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
                _updateRange(liveLeft, liveWidth + details.delta.dx);
              },
              onHorizontalDragEnd: (_) => controller.flushCurrentTimeView(),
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
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Container(
          width: 6,
          decoration: BoxDecoration(
            color: Colors.redAccent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}
