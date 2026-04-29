import 'dart:math';
import 'package:flutter/material.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';

class SwipeCardStack extends StatelessWidget {
  final List<EventModel> events;
  final int topIndex;
  final int visibleCount;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final void Function(EventModel event)? onSwipeUp;

  const SwipeCardStack({
    super.key,
    required this.events,
    this.topIndex = 0,
    this.visibleCount = 3,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onSwipeUp,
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
      final scale = 1.0 - pos * 0.035;
      final translateY = pos * 14.0;

      final child = pos == 0
          ? SwipeCardDraggable(
              event: events[i],
              onSwipeLeft: onSwipeLeft,
              onSwipeRight: onSwipeRight,
              onSwipeUp: onSwipeUp != null ? () => onSwipeUp!(events[i]) : null,
            )
          : RepaintBoundary(
              child: IgnorePointer(child: SwipeCard(event: events[i])),
            );

      visibleCards.add(
        Transform.scale(
          scale: scale,
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: child,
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
