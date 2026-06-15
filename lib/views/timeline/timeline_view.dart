import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'widgets/widgets.dart';
import 'package:softwarefornature/utilities/utilities.dart';

class TimelineView extends StatelessWidget {
  const TimelineView({super.key, required this.mainController});

  final MainController mainController;

  @override
  Widget build(BuildContext context) {
    final verticalController = ScrollController();
    const minTimelineWidth = 1200.0;
    const eventHeight = 50.0;
    const minimapHeight = 80.0;
    const rowBaseHeight = 150.0;

    final activePreset = guessPreset(mainController.currentTimeView);

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        width: MediaQuery.sizeOf(context).width,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              child: Row(
                children: [
                  const Spacer(),
                  SizedBox(
                    width: 200,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        for (final group in mainController.groups)
                          GroupWidget(group: group),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              color: Colors.grey.shade200,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => shiftTimeViewByPreset(
                      mainController,
                      activePreset,
                      -1,
                    ),
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Previous',
                  ),
                  Expanded(
                    child: Text(
                      '${formatDate(mainController.baseTimeView.start)}  -  ${formatDate(mainController.baseTimeView.end)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if ((mainController.baseTimeView.start.isBefore(
                            DateTime.now(),
                          ) ||
                          mainController.baseTimeView.start.isAfter(
                            DateTime.now(),
                          )) &&
                      (mainController.baseTimeView.end.isAfter(
                            DateTime.now(),
                          ) ||
                          mainController.baseTimeView.end.isBefore(
                            DateTime.now(),
                          )))
                    IconButton(
                      onPressed: () {
                        final now = DateTime.parse(
                          DateTime.now().toString().split(' ')[0],
                        );
                        mainController.updateBaseTimeView(
                          DateTimeRange(
                            start: now,
                            end: now.add(const Duration(days: 1)),
                          ),
                        );
                      },
                      icon: const Icon(Icons.today),
                      tooltip: 'Go to Today',
                    ),
                  IconButton(
                    onPressed: () => shiftTimeViewByPreset(
                      mainController,
                      activePreset,
                      1,
                    ),
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 160),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: TimelineMinimap(
                      controller: mainController,
                      height: minimapHeight,
                      verticalController: verticalController,
                    ),
                  ),
                ],
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final tickSet = buildTimeTicks(
                  mainController.currentTimeView,
                );
                final ticks = tickSet.ticks;
                final timelineWidth = math.max(
                  minTimelineWidth,
                  constraints.maxWidth - 161,
                );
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  for (final tick in ticks)
                                    SizedBox(
                                      width: segmentWidth,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          formatTick(
                                            tick,
                                            tickSet.timeTick,
                                          ),
                                          style: Theme.of(
                                            context,
                                          ).textTheme.labelSmall,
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
                  itemCount: mainController.categories.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: Colors.grey.shade300),
                  itemBuilder: (context, index) {
                    final category = mainController.categories[index];
    
                    return TimelineLane(
                      key: ValueKey(category),
                      controller: mainController,
                      category: category,
                      minTimelineWidth: minTimelineWidth,
                      eventHeight: eventHeight,
                      rowBaseHeight: rowBaseHeight,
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

class GroupWidget extends StatelessWidget {
  const GroupWidget({super.key, this.group});

  final Map<String, String>? group;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 35,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        //temporary color switcher, as we have only 3 template groups with set colours, in reality should check if color can be parsed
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
