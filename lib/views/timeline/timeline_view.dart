import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'widgets/widgets.dart';

class TimelineView extends StatelessWidget {
  const TimelineView({super.key});


  List<_EventLaneEntry> _buildLanes(List<Map<String, String>> events) {
    final parsed = <_EventTime>[];

    for (final event in events) {
      final startRaw = event['StartDate'];
      final endRaw = event['EndDate'];

      if (startRaw == null || endRaw == null) {
        continue;
      }

      parsed.add(
        _EventTime(
          event: event,
          start: DateTime.parse(startRaw),
          end: DateTime.parse(endRaw),
        ),
      );
    }

    parsed.sort((a, b) => a.start.compareTo(b.start));

    final lanes = <List<_EventTime>>[];
    final placements = <_EventLaneEntry>[];

    for (final item in parsed) {
      var assignedLane = -1;

      for (var i = 0; i < lanes.length; i++) {
        final lane = lanes[i];
        final overlaps = lane.any(
          (existing) =>
              item.start.isBefore(existing.end) &&
              item.end.isAfter(existing.start),
        );

        if (!overlaps) {
          assignedLane = i;
          lane.add(item);
          break;
        }
      }

      if (assignedLane == -1) {
        lanes.add([item]);
        assignedLane = lanes.length - 1;
      }

      placements.add(
        _EventLaneEntry(
          event: item.event,
          laneIndex: assignedLane,
        ),
      );
    }

    return placements;
  }

  String _formatDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');

    return '$year-$month-$day $hour:$minute';
  }


  @override
  Widget build(BuildContext context) {
    final timelineController = context.watch<TimelineController>();
    final verticalController = ScrollController();
    final horizontalController = ScrollController();
    const minTimelineWidth = 1600.0;
    const eventHeight = 50.0;
    const minimapHeight = 80.0;
    const rowBaseHeight = 150.0;

    final activePreset = guessPreset(timelineController.currentTimeView);

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        width: MediaQuery.sizeOf(context).width,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, top: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TimeRangeSelector(
                  initialAnchor: timelineController.currentTimeView.start,
                  initialPreset:
                      guessPreset(timelineController.currentTimeView),
                  onChange: (anchor, preset) =>
                      applyPreset(timelineController, anchor, preset),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minimapWidth =
                      math.min(constraints.maxWidth, 250.0);

                  return Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: minimapWidth,
                      child: _TimelineMinimap(
                        controller: timelineController,
                        height: minimapHeight,
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.grey.shade200,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => shiftTimeViewByPreset(
                      timelineController,
                      activePreset,
                      -1,
                    ),
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Previous',
                  ),
                  Expanded(
                    child: Text(
                      '${_formatDate(timelineController.currentTimeView.start)}  -  ${_formatDate(timelineController.currentTimeView.end)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: () => shiftTimeViewByPreset(
                      timelineController,
                      activePreset,
                      1,
                    ),
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next',
                  ),
                ],
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
              final tickSet =
                  buildTimeTicks(timelineController.currentTimeView);
              final ticks = tickSet.ticks;
                final timelineWidth =
                    math.max(minTimelineWidth, constraints.maxWidth - 161);
                final availableWidth = math.max(0.0, timelineWidth - 24);
                final segmentWidth = availableWidth / ticks.length;

                return SizedBox(
                  height: 26,
                  child: Row(
                    children: [
                      const SizedBox(width: 160),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          controller: horizontalController,
                          child: SizedBox(
                            width: timelineWidth,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  for (final tick in ticks)
                                    SizedBox(
                                      width: segmentWidth,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            formatTick(tick, tickSet.timeTick),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            
            Expanded(
              child: Scrollbar(
                controller: verticalController,
                thumbVisibility: true,
                child: ListView.separated(
                  controller: verticalController,
                  itemCount: timelineController.categories.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: Colors.grey.shade300),
                  itemBuilder: (context, index) {
                    final category = timelineController.categories[index];

                    return SingleChildScrollView(
                      child: LayoutBuilder(
                        builder: (context, rowConstraints) {
                          final rowEvents =
                              timelineController.getEventsForRow(category);
                          final placements = _buildLanes(rowEvents);
                          final laneHeight = eventHeight + 8;
                          final laneCount = placements.isEmpty
                              ? 1
                              : placements
                                      .map((e) => e.laneIndex)
                                      .reduce(math.max) +
                                  1;
                          final neededHeight = laneCount * laneHeight + 16;
                          final rowHeight = math.max(rowBaseHeight, neededHeight);

                          return SizedBox(
                            height: rowHeight,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 160,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      category,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                ),
                                const VerticalDivider(width: 1),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final timelineWidth = math.max(
                                        minTimelineWidth,
                                        constraints.maxWidth,
                                      );

                                      return Scrollbar(
                                        controller: horizontalController,
                                        thumbVisibility: true,
                                        notificationPredicate: (n) =>
                                            n.depth == 1,
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          controller: horizontalController,
                                          child: SizedBox(
                                            width: timelineWidth,
                                            height: rowHeight,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade100,
                                              ),
                                              child: Align(
                                                alignment: Alignment.centerLeft,
                                                child: Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final totalLaneHeight =
                                                          laneCount * laneHeight;
                                                      final startTop =
                                                          (rowHeight -
                                                                  totalLaneHeight) /
                                                              2;

                                                      return Stack(
                                                        children: [
                                                          for (final placement
                                                              in placements)
                                                            Builder(
                                                              builder: (context) {
                                                                final event =
                                                                    placement.event;
                                                                final start =
                                                                    DateTime.parse(
                                                                  event['StartDate']!,
                                                                );
                                                                final end =
                                                                    DateTime.parse(
                                                                  event['EndDate']!,
                                                                );
                                                                final clamped =
                                                                    timelineController
                                                                        .clampToView(
                                                                  start,
                                                                  end,
                                                                );
                                                                final left =
                                                                    timelineController
                                                                        .positionFor(
                                                                  clamped.start,
                                                                  timelineWidth,
                                                                );
                                                                final width =
                                                                    timelineController
                                                                        .widthFor(
                                                                  clamped.start,
                                                                  clamped.end,
                                                                  timelineWidth,
                                                                );
                                                                final top = startTop +
                                                                    placement
                                                                        .laneIndex *
                                                                    laneHeight;

                                                                return Positioned(
                                                                  left: left,
                                                                  top: top,
                                                                  child: SizedBox(
                                                                    width: width,
                                                                    height: eventHeight,
                                                                    child: EventWidget(
                                                                      event: event,
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineMinimap extends StatelessWidget {
  const _TimelineMinimap({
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
      ),
    );
  }
}

class _MinimapEventsPainter extends CustomPainter {
  _MinimapEventsPainter({
    required this.events,
    required this.categories,
    required this.viewRange,
  });

  final List<Map<String, String>> events;
  final List<String> categories;
  final DateTimeRange viewRange;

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
        width: 4,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _EventTime {
  _EventTime({
    required this.event,
    required this.start,
    required this.end,
  });

  final Map<String, String> event;
  final DateTime start;
  final DateTime end;
}

class _EventLaneEntry {
  _EventLaneEntry({
    required this.event,
    required this.laneIndex,
  });

  final Map<String, String> event;
  final int laneIndex;
}


class EventWidget extends StatelessWidget {
  const EventWidget({super.key, this.event});

  final Map<String, String>? event;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blueAccent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        event?['Name'] ?? 'Unknown Event',
        style: const TextStyle(color: Colors.white, fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
