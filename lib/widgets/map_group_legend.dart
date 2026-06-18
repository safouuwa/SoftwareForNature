import 'package:flutter/material.dart';

import '../models/group.dart';

class MapGroupLegend extends StatelessWidget {
  const MapGroupLegend({super.key, required this.groups});

  final List<Group> groups;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final group in groups) GroupWidget(group: group)],
      ),
    );
  }
}

class GroupWidget extends StatelessWidget {
  const GroupWidget({super.key, this.group});

  final Group? group;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 35,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: group?.color ?? Colors.grey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        group?.name ?? 'Unknown Group',
        style: const TextStyle(color: Colors.white, fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
