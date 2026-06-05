import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'widgets/widgets.dart';
import 'package:softwarefornature/utilities/utilities.dart';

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



  @override
  Widget build(BuildContext context) {
    final timelineController = context.watch<TimelineController>();
    final verticalController = ScrollController();
    const minTimelineWidth = 1600.0;
    const eventHeight = 50.0;
    const minimapHeight = 80.0;
    const rowBaseHeight = 150.0;

    final activePreset = guessPreset(timelineController.currentTimeView);

    return Column(
      children: [
        Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, top: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TimeRangeSelector(
                  initialAnchor: timelineController.currentTimeView.start,
                  initialPreset:
                      guessPreset(timelineController.currentTimeView),
                  onChange: (anchor, preset, end) =>
                      applyPreset(timelineController, anchor, preset, end),
                ),
              ),
            ),
        Spacer(),
        Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.5,
            width: MediaQuery.sizeOf(context).width,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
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
                              child: TimelineMinimap(
                                controller: timelineController,
                                height: minimapHeight,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Spacer(),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: SizedBox(
                        width: 200,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final group in timelineController.groups)
                              GroupWidget(group: group),
                          ],
                        ),
                      ),
                    )
                  ],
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
                          '${formatDate(timelineController.currentTimeView.start)}  -  ${formatDate(timelineController.currentTimeView.end)}',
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
                              final laneHeight = 45.0;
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
        
                                          return SizedBox(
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
                                                                      group: timelineController.getGroupForEvent(event),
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
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
  const EventWidget({super.key, this.event, this.group});

  final Map<String, String>? event;
  final Map<String, String>? group;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration( //temporary color switcher, as we have only 3 template groups with set colours, in reality should check if color can be parsed
        color: group?['Color'] == 'blue'
            ? Colors.blueAccent
            : group?['Color'] == 'green'
                ? Colors.greenAccent
                : Colors.redAccent,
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



class GroupWidget extends StatelessWidget {
  const GroupWidget({super.key, this.group});

  final Map<String, String>? group;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 35,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration( //temporary color switcher, as we have only 3 template groups with set colours, in reality should check if color can be parsed
        color: group?['Color'] == 'blue'
            ? Colors.blueAccent
            : group?['Color'] == 'green'
                ? Colors.greenAccent
                : Colors.redAccent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        group?['Name'] ?? 'Unknown Group',
        style: const TextStyle(color: Colors.white, fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
