import 'dart:math';
import 'package:flutter/material.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';

class SwipeCardStack extends StatefulWidget {
  final List<EventModel> events;
  final int topIndex;
  final int visibleCount;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final void Function(EventModel event)? onSwipeUp;
  final GlobalKey? topCardKey;

  const SwipeCardStack({
    super.key,
    required this.events,
    this.topIndex = 0,
    this.visibleCount = 3,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onSwipeUp,
    this.topCardKey,
  });

  @override
  State<SwipeCardStack> createState() => _SwipeCardStackState();
}

class _SwipeCardStackState extends State<SwipeCardStack>
    with TickerProviderStateMixin {
  late AnimationController _flyController;
  late AnimationController _deckController;

  // Tracks the pending commit direction: 1 = right, -1 = left, 0 = none
  int _pendingDirection = 0;
  bool _isCommitting = false;

  @override
  void initState() {
    super.initState();
    _flyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _deckController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _flyController.dispose();
    _deckController.dispose();
    super.dispose();
  }

  void _onSwipeCommit(int direction) {
    if (_isCommitting) return;
    setState(() {
      _isCommitting = true;
      _pendingDirection = direction;
    });

    _flyController.reset();
    _deckController.reset();

    _flyController.forward();
    _deckController.forward();

    _flyController.addStatusListener(_onFlyComplete);
  }

  void _onFlyComplete(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _flyController.removeStatusListener(_onFlyComplete);

    if (_pendingDirection > 0) {
      widget.onSwipeRight?.call();
    } else {
      widget.onSwipeLeft?.call();
    }

    if (mounted) {
      setState(() {
        _isCommitting = false;
        _pendingDirection = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty || widget.topIndex >= widget.events.length) {
      return const SizedBox.shrink();
    }

    final screenSize = MediaQuery.of(context).size;
    final end = min(widget.topIndex + widget.visibleCount, widget.events.length);
    final visibleCards = <Widget>[];

    for (int i = end - 1; i >= widget.topIndex; i--) {
      final pos = i - widget.topIndex;

      Widget child;
      if (pos == 0) {
        child = _isCommitting
            ? _buildFlyingTopCard(screenSize)
            : SwipeCardDraggable(
                key: widget.topCardKey ?? ValueKey(widget.events[i].id),
                event: widget.events[i],
                onSwipeLeft: () => _onSwipeCommit(-1),
                onSwipeRight: () => _onSwipeCommit(1),
                onSwipeUp: widget.onSwipeUp != null
                    ? () => widget.onSwipeUp!(widget.events[i])
                    : null,
              );
      } else {
        child = RepaintBoundary(
          child: IgnorePointer(child: SwipeCard(event: widget.events[i])),
        );
      }

      final cardWidget = pos == 0
          ? child
          : _buildAnimatedBackCard(pos, child);

      visibleCards.add(cardWidget);
    }

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: visibleCards,
    );
  }

  Widget _buildFlyingTopCard(Size screenSize) {
    final endDx = _pendingDirection > 0
        ? screenSize.width * 1.5
        : -screenSize.width * 1.5;
    final endDy = -screenSize.height * 0.15;
    final endAngle = _pendingDirection * 0.5;

    return AnimatedBuilder(
      animation: _flyController,
      builder: (context, child) {
        final t = CurvedAnimation(
          parent: _flyController,
          curve: Curves.easeIn,
        ).value;
        return Transform.translate(
          offset: Offset(endDx * t, endDy * t),
          child: Transform.rotate(
            angle: endAngle * t,
            child: child,
          ),
        );
      },
      child: SwipeCard(event: widget.events[widget.topIndex]),
    );
  }

  Widget _buildAnimatedBackCard(int pos, Widget child) {
    // Pos 1: from (14px, scale 0.965) → (0px, scale 1.0)
    // Pos 2: from (28px, scale 0.930) → (14px, scale 0.965)
    final fromTranslateY = pos * 14.0;
    final toTranslateY = (pos - 1) * 14.0;
    final fromScale = 1.0 - pos * 0.035;
    final toScale = 1.0 - (pos - 1) * 0.035;

    return AnimatedBuilder(
      animation: _deckController,
      builder: (context, child) {
        final t = CurvedAnimation(
          parent: _deckController,
          curve: Curves.easeOut,
        ).value;
        final scale = _isCommitting
            ? _lerp(fromScale, toScale, t)
            : fromScale;
        final translateY = _isCommitting
            ? _lerp(fromTranslateY, toTranslateY, t)
            : fromTranslateY;

        return Transform.scale(
          scale: scale,
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

double _lerp(double a, double b, double t) => a + (b - a) * t;
