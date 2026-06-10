import 'package:flutter/material.dart';

class MapGroupLegend extends StatelessWidget {
  const MapGroupLegend({super.key, required this.groups});

  final List<Map<String, String>> groups;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: groups.map((group) {
        return Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Color(int.parse(group['color']!)),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            group['name']!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        );
      }).toList(),
    );
  }
}
