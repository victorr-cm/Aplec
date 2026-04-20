import 'package:flutter/material.dart';

class Comarca {
  final String id;
  final String name;
  final bool isUnlocked;
  final Color color;

  Comarca({
    required this.id,
    required this.name,
    this.isUnlocked = false,
    this.color = const Color(0xFFD4A017),
  });

  Comarca copyWith({bool? isUnlocked}) {
    return Comarca(
      id: id,
      name: name,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      color: color,
    );
  }
}
