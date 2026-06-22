import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';

import '../models/models.dart';

class _EventTime {
  _EventTime({required this.event, required this.start, required this.end});

  final Event event;
  final DateTime start;
  final DateTime end;
}

class _EventLaneEntry {
  _EventLaneEntry({required this.event, required this.laneIndex});

  final Event event;
  final int laneIndex;
}

class TimelineLane extends StatelessWidget {
  const TimelineLane({
    super.key,
    required this.controller,
    required this.category,
    required this.minTimelineWidth,
    required this.eventHeight,
    required this.rowBaseHeight,
    this.labelWidth = 160.0,
    this.compactLabel = false,
  });

  final MainController controller;
  final Category category;
  final double minTimelineWidth;
  final double eventHeight;
  final double rowBaseHeight;
  final double labelWidth;
  final bool compactLabel;

  static const double _laneHeight = 40.0;
  static const double _collapsedHeight = 48.0;
  static const double _instantWidth = 48.0;

  /// The category's PNG icon, falling back to its first letter if the asset
  /// is missing.
  Widget _categoryIcon(BuildContext context, double size) {
    return Image.asset(
      category.iconPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Text(
        category.name.isNotEmpty
            ? category.name.characters.first.toUpperCase()
            : '?',
        style: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }

  List<_EventLaneEntry> _buildLanes(List<Event> events) {
    final parsed = <_EventTime>[];

    for (final event in events) {
      parsed.add(
        _EventTime(
          event: event,
          start: event.startdate,
          end: event.enddate,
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
        _EventLaneEntry(event: item.event, laneIndex: assignedLane),
      );
    }

    return placements;
  }

  @override
  Widget build(BuildContext context) {
    final mainController = controller;
    final collapsed = mainController.isCollapsed(category);

    return SingleChildScrollView(
      child: LayoutBuilder(
        builder: (context, rowConstraints) {
          final placements = _buildLanes(
            mainController.getEventsForRow(category),
          );
          final laneHeight = _laneHeight;
          final laneCount = placements.isEmpty
              ? 1
              : placements.map((e) => e.laneIndex).reduce(math.max) + 1;
          final neededHeight = laneCount * laneHeight + 16;
          final rowHeight = collapsed
              ? _collapsedHeight
              : math.max(rowBaseHeight, neededHeight);

          return SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                SizedBox(
                  width: labelWidth,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compactLabel ? 4 : 12,
                    ),
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                            iconSize: 20,
                            icon: Icon(
                              collapsed
                                  ? Icons.chevron_right
                                  : Icons.expand_more,
                            ),
                            tooltip: collapsed ? 'Expand' : 'Collapse',
                            onPressed: () {
                              mainController.toggleCollapsed(category);
                            },
                          ),
                        ),
                        Center(
                          child: compactLabel
                              ? Tooltip(
                                  message: category.name,
                                  child: _categoryIcon(context, 28),
                                )
                              : Text(
                                  category.name,
                                  style:
                                      Theme.of(context).textTheme.titleSmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                        if (!compactLabel)
                          Align(
                            alignment: Alignment.topRight,
                            child: Tooltip(
                              message: category.name,
                              child: _categoryIcon(context, 24),
                            ),
                          ),
                        if (controller.categories.first.id != category.id)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: InkWell(
                              onTap: () => mainController.shiftToTop(category),
                              child: Icon(Icons.arrow_upward),
                            ),
                          ),
                      ],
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

                      return SizedBox(
                        width: timelineWidth,
                        height: rowHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                          ),
                          child: collapsed
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: SizedBox.expand(
                                    child: CustomPaint(
                                      painter: _LanePreviewPainter(
                                        controller: mainController,
                                        placements: placements,
                                        timelineWidth: timelineWidth,
                                      ),
                                    ),
                                  ),
                                )
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Builder(
                                      builder: (context) {
                                        final totalLaneHeight =
                                            laneCount * laneHeight;
                                        final startTop =
                                            (rowHeight - totalLaneHeight) / 2;

                                        return Stack(
                                          children: [
                                            for (final placement in placements)
                                              Builder(
                                                builder: (context) {
                                                  final event = placement.event;
                                                  final start = event.startdate;
                                                  final end = event.enddate;
                                                  final clamped = mainController
                                                      .clampToView(start, end);
                                                  final left = mainController
                                                      .positionFor(
                                                        clamped.start,
                                                        timelineWidth,
                                                      );
                                                  final width = mainController
                                                      .widthFor(
                                                        clamped.start,
                                                        clamped.end,
                                                        timelineWidth,
                                                      );

                                                  final isInstant = !end
                                                      .isAfter(start);
                                                  final renderWidth = isInstant
                                                      ? _instantWidth
                                                      : width;
                                                  final top =
                                                      startTop +
                                                      placement.laneIndex *
                                                          laneHeight;

                                                  return Positioned(
                                                    left: left,
                                                    top: top,
                                                    child: SizedBox(
                                                      width: renderWidth,
                                                      height: eventHeight,
                                                      child: EventWidget(
                                                        event: event,
                                                        group: mainController
                                                            .getGroupForEvent(
                                                              event,
                                                            ),
                                                        controller:
                                                            mainController,
                                                        isInstant: isInstant,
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
  }
}

class EventWidget extends StatelessWidget {
  const EventWidget({
    super.key,
    this.event,
    this.group,
    required this.controller,
    this.isInstant = false,
  });

  final Event? event;
  final Group? group;
  final MainController controller;
  final bool isInstant;

  bool get checkbox =>
      event != null && controller.selectedEvents.any((ev) => ev.id == event!.id);

  static const double _iconsWidth = 84.0;
  static const double _checkboxWidth = 48.0;
  static const double _minNameWidth = 28.0;
  static const double _checkboxSlot = 36.0;

  Widget _buildCheckbox() {
    return Checkbox(
      value: checkbox,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      onChanged: (bool? value) {
        controller.toggleSelectedEvents(event!);
      },
      checkColor: Colors.black,
      fillColor: WidgetStateProperty.resolveWith<Color>(
        (Set<WidgetState> states) => Colors.white,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final highlighted = event != null && controller.isHighlighted(event!);
    final color = group?.color ?? Colors.grey;

    if (isInstant) {
      return InkWell(
        onTap: () => controller.toggleEventSelection(event!),
        customBorder: const CircleBorder(),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: highlighted ? 3 : 2,
            ),
          ),
          alignment: Alignment.center,
          child: _buildCheckbox(),
        ),
      );
    }

    return InkWell(
      onTap: () => controller.toggleEventSelection(event!),
      child: Container(
        height: 50,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        padding: const EdgeInsets.all(8),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        // Painted over the pill without affecting layout, so the ring adds no inset.
        foregroundDecoration: highlighted
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 3),
              )
            : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final available = constraints.maxWidth;
            final showIcons =
                available >= _checkboxWidth + _minNameWidth + _iconsWidth;

            return Stack(
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.centerLeft,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: _checkboxSlot),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          event?.title ?? 'Unknown Event',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (showIcons) ...[
                        if (event!.startdate.isBefore(
                          controller.baseTimeView.start,
                        ))
                          Icon(Icons.arrow_back, color: Colors.red),
                        if (event!.enddate.isAfter(controller.baseTimeView.end))
                          Icon(Icons.arrow_forward, color: Colors.red),
                        if (event!.hasImage) const Icon(Icons.image),
                        if (controller.commentCount(event!) > 0) ...[
                          const Icon(Icons.comment),
                          Text(
                            controller.commentCount(event!) > 9
                                ? '9+'
                                : '${controller.commentCount(event!)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _buildCheckbox(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LanePreviewPainter extends CustomPainter {
  _LanePreviewPainter({
    required this.controller,
    required this.placements,
    required this.timelineWidth,
  });

  final MainController controller;
  final List<_EventLaneEntry> placements;
  final double timelineWidth;

  Color _colorFor(Event event) {
    return controller.getGroupForEvent(event)?.color ?? Colors.grey;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (placements.isEmpty) {
      return;
    }

    final laneCount = placements.map((e) => e.laneIndex).reduce(math.max) + 1;
    final laneSlot = size.height / laneCount;
    final barHeight = math.max(3.0, laneSlot * 0.55);
    final paint = Paint();
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.9);

    for (final placement in placements) {
      final event = placement.event;
      final start = event.startdate;
      final end = event.enddate;
      final clamped = controller.clampToView(start, end);
      final left = controller.positionFor(clamped.start, timelineWidth);
      final width = controller.widthFor(
        clamped.start,
        clamped.end,
        timelineWidth,
      );
      final top = placement.laneIndex * laneSlot + (laneSlot - barHeight) / 2;
      final rect = Rect.fromLTWH(left, top, math.max(2, width), barHeight);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3));

      paint.color = _colorFor(event);
      canvas.drawRRect(rrect, paint);
      canvas.drawRRect(rrect, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LanePreviewPainter oldDelegate) {
    return oldDelegate.placements != placements ||
        oldDelegate.timelineWidth != timelineWidth;
  }
}
