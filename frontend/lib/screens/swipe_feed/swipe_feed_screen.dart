import 'package:flutter/material.dart';
import 'package:aplec/screens/swipe_feed/mock_events.dart';
import 'package:aplec/widgets/swipe_card_stack.dart';

class SwipeFeedScreen extends StatefulWidget {
  const SwipeFeedScreen({super.key});

  @override
  State<SwipeFeedScreen> createState() => _SwipeFeedScreenState();
}

class _SwipeFeedScreenState extends State<SwipeFeedScreen> {
  final int _topIndex = 0;

  void _onSwipeRight() {
    final event = mockSwipeEvents[_topIndex];
    debugPrint('swipe right on ${event.id}');
  }

  void _onSwipeLeft() {
    final event = mockSwipeEvents[_topIndex];
    debugPrint('swipe left on ${event.id}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Descubrir')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: SwipeCardStack(
            events: mockSwipeEvents,
            topIndex: _topIndex,
            onSwipeLeft: _onSwipeLeft,
            onSwipeRight: _onSwipeRight,
          ),
        ),
      ),
    );
  }
}
