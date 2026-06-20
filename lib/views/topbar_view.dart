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
            Spacer(),
            _ManageGroupsButton(),
            _ManageEventsButton(),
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

class _ManageGroupsButton extends StatelessWidget {
  const _ManageGroupsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.group_outlined,
      label: 'Groups',
      onTap: () => showGroupSideSheet(context),
    );
  }
}

class _ManageEventsButton extends StatelessWidget {
  const _ManageEventsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.add_location_alt_outlined,
      label: 'Create Event',
      onTap: () => showEventSideSheet(context),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFCBD5E1)),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: const Color(0xFF8B5CF6)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}