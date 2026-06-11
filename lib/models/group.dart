import 'package:flutter/material.dart';

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.color,
    required this.membersID,
  });

  final int id;
  final String name;
  final Color color;
  final List<String> membersID;
}
