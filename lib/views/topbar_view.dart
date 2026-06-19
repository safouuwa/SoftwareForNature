import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/views/views.dart';

import '../widgets/widgets.dart';

class TopBarView extends StatelessWidget {
  const TopBarView({super.key, required this.mainController});

  final MainController mainController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, top: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TimeRangeSelector(
                  initialAnchor: mainController.currentTimeView.start,
                  initialPreset: guessPreset(mainController.currentTimeView),
                  onChange: (anchor, preset, end) =>
                      applyPreset(mainController, anchor, preset, end),
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 12),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportView(
                        controller: mainController,
                        reportController: context.watch<ReportController>(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.description),
                label: const Text('Generate report'),
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        Divider(),
      ],
    );
  }
}
