import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';

class TimelineView extends StatelessWidget {
  const TimelineView({super.key});

  @override
  Widget build(BuildContext context) {
    final timelineController = TimelineController();
    final verticalController = ScrollController();
    final horizontalController = ScrollController();

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        width: MediaQuery.sizeOf(context).width,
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
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            category,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: Scrollbar(
                          controller: horizontalController,
                          thumbVisibility: true,
                          notificationPredicate: (n) => n.depth == 1,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            controller: horizontalController,
                            child: SizedBox(
                              width: 1600,
                              height: 150,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                ),
                                child: const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text('Timeline content'),
                                  ),
                                ),
                              ),
                            ),
                          ),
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
    );
  }
}
