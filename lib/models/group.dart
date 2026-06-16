import 'package:flutter/material.dart';

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.color,
  });

  final int id;
  final String name;
  final Color color;

  factory Group.fromMap(Map<String, Object?> map) => Group(
        id:    map['id'] as int,
        name:  map['name'] as String,
        color: Color(map['color'] as int),
      );

  Group copyWith({String? name, Color? color}) => Group(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
      );
}
