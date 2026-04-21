import 'package:flutter/material.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

class SwipeCardDraggable extends StatefulWidget {
  final EventModel event;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;

  const SwipeCardDraggable({
    super.key,
    required this.event,
    this.onSwipeLeft,
    this.onSwipeRight,
  });

  @override
  State<SwipeCardDraggable> createState() => _SwipeCardDraggableState();
}

class _SwipeCardDraggableState extends State<SwipeCardDraggable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<Offset> _snapAnimation;
  Offset _dragOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _snapAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.addListener(() {
      setState(() => _dragOffset = _snapAnimation.value);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _controller.stop();
    setState(() => _dragOffset += details.delta);
  }

  void _onPanEnd(DragEndDetails _, double screenWidth) {
    final dx = _dragOffset.dx;
    if (dx.abs() > screenWidth * 0.30) {
      if (dx > 0) {
        widget.onSwipeRight?.call();
      } else {
        widget.onSwipeLeft?.call();
      }
    }
    _snapBack();
  }

  void _snapBack() {
    final from = _dragOffset;
    _snapAnimation = Tween<Offset>(
      begin: from,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dx = _dragOffset.dx;
    final angle = (dx / screenWidth) * 0.35;
    final opacity = (dx.abs() / (screenWidth * 0.5)).clamp(0.0, 0.4);
    final overlayColor = dx > 0
        ? Colors.green.withValues(alpha: opacity)
        : Colors.red.withValues(alpha: opacity);

    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: (details) => _onPanEnd(details, screenWidth),
      child: Transform.translate(
        offset: _dragOffset,
        child: Transform.rotate(
          angle: angle,
          child: Stack(
            children: [
              SwipeCard(event: widget.event),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: ColoredBox(color: overlayColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
