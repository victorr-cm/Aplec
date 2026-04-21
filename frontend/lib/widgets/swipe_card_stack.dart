import 'dart:math';
import 'package:flutter/material.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

class SwipeCardStack extends StatelessWidget {
  final List<EventModel> events;
  final int topIndex;
  final int visibleCount;

  const SwipeCardStack({
    super.key,
    required this.events,
    this.topIndex = 0,
    this.visibleCount = 3,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty || topIndex >= events.length) {
      return const SizedBox.shrink();
    }

    final end = min(topIndex + visibleCount, events.length);
    final visibleCards = <Widget>[];

    for (int i = end - 1; i >= topIndex; i--) {
      final pos = i - topIndex;
      final scale = 1.0 - pos * 0.04;
      final translateY = pos * 40.0;

      visibleCards.add(
        Transform.scale(
          scale: scale,
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: IgnorePointer(
              ignoring: pos != 0,
              child: SwipeCard(event: events[i]),
            ),
          ),
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: visibleCards,
    );
  }
}
