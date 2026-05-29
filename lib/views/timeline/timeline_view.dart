import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';

class TimelineView extends StatelessWidget {
  const TimelineView({super.key});

  String _formatDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  void _shiftTimeView(TimelineController controller, int days) {
    controller.updateCurrentTimeView(
      DateTimeRange(
        start: controller.currentTimeView.start.add(Duration(days: days)),
        end: controller.currentTimeView.end.add(Duration(days: days)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timelineController = context.watch<TimelineController>();
    final verticalController = ScrollController();
    final horizontalController = ScrollController();
    const minTimelineWidth = 1600.0;
    const eventHeight = 50.0;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        width: MediaQuery.sizeOf(context).width,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.grey.shade200,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftTimeView(timelineController, -1),
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Previous day',
                  ),
                  Expanded(
                    child: Text(
                      '${_formatDate(timelineController.currentTimeView.start)}  -  ${_formatDate(timelineController.currentTimeView.end)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftTimeView(timelineController, 1),
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next day',
                  ),
                ],
              ),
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
                      child: SizedBox(
                        height: 150,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 160,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  category,
                                  style: Theme.of(context).textTheme.titleSmall,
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
                                    notificationPredicate: (n) => n.depth == 1,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      controller: horizontalController,
                                      child: SizedBox(
                                        width: timelineWidth,
                                        height: 150,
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
                                              child: Stack(
                                                children: [
                                                  for (var event
                                                      in timelineController
                                                          .getEventsForRow(category))
                                                    Builder(
                                                      builder: (context) {
                                                        final start =
                                                            DateTime.parse(
                                                          event['StartDate']!,
                                                        );
                                                        final end = DateTime.parse(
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

                                                        return Positioned(
                                                          left: left,
                                                          top: (150 - eventHeight) / 2,
                                                          child: SizedBox(
                                                            width: width,
                                                            height: eventHeight,
                                                            child: EventWidget(event: event),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                ],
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
