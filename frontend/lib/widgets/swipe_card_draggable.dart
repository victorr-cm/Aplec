import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

enum _DragAxis { horizontal, vertical }

class SwipeCardDraggable extends StatefulWidget {
  final EventModel event;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeUp;

  const SwipeCardDraggable({
    super.key,
    required this.event,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onSwipeUp,
  });

  @override
  State<SwipeCardDraggable> createState() => _SwipeCardDraggableState();
}

class _SwipeCardDraggableState extends State<SwipeCardDraggable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<Offset> _snapAnimation;
  Offset _dragOffset = Offset.zero;
  _DragAxis? _lockedAxis;

  static const double _horizontalThreshold = 350.0;
  static const double _verticalThreshold = 200.0;
  static const double _axisLockThreshold = 6.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _snapAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.addListener(() {
      setState(() => _dragOffset = _snapAnimation.value);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails _) {
    _controller.stop();
    setState(() {
      _lockedAxis = null;
      _dragOffset = Offset.zero;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _controller.stop();

    if (_lockedAxis == null) {
      final absDx = details.delta.dx.abs();
      final absDy = details.delta.dy.abs();
      if (absDx > _axisLockThreshold || absDy > _axisLockThreshold) {
        final isVertical = absDy > absDx;
        setState(() {
          _lockedAxis = isVertical ? _DragAxis.vertical : _DragAxis.horizontal;
          _dragOffset += isVertical
              ? Offset(0, details.delta.dy)
              : Offset(details.delta.dx, 0);
        });
      }
      return;
    }

    setState(() {
      if (_lockedAxis == _DragAxis.horizontal) {
        _dragOffset += Offset(details.delta.dx, 0);
      } else {
        _dragOffset += Offset(0, details.delta.dy);
      }
    });
  }

  void _onPanEnd(DragEndDetails _, double screenWidth) {
    if (_lockedAxis == _DragAxis.vertical && _dragOffset.dy <= -_verticalThreshold) {
      setState(() => _dragOffset = Offset.zero);
      widget.onSwipeUp?.call();
      return;
    }

    if (_lockedAxis == _DragAxis.horizontal &&
        _dragOffset.dx.abs() >= _horizontalThreshold) {
      if (_dragOffset.dx > 0) {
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
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dx = _dragOffset.dx;
    final isHorizontal = _lockedAxis == _DragAxis.horizontal;

    final angle = isHorizontal ? (dx / screenSize.width) * 0.35 : 0.0;
    final overlayOpacity = isHorizontal
        ? (dx.abs() / (screenSize.width * 0.5)).clamp(0.0, 0.4)
        : 0.0;
    final overlayColor = dx > 0
        ? Colors.green.withValues(alpha: overlayOpacity)
        : Colors.red.withValues(alpha: overlayOpacity);

    final likeOpacity = isHorizontal
        ? ((dx - 50) / 150).clamp(0.0, 1.0)
        : 0.0;
    final nopeOpacity = isHorizontal
        ? ((-dx - 50) / 150).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: (details) => _onPanEnd(details, screenSize.width),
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
              if (likeOpacity > 0)
                Positioned(
                  top: 40,
                  left: 24,
                  child: Opacity(
                    opacity: likeOpacity,
                    child: Transform.rotate(
                      angle: -0.26,
                      child: _StampLabel(
                        text: "M'AGRADA",
                        color: Colors.green.shade400,
                      ),
                    ),
                  ),
                ),
              if (nopeOpacity > 0)
                Positioned(
                  top: 40,
                  right: 24,
                  child: Opacity(
                    opacity: nopeOpacity,
                    child: Transform.rotate(
                      angle: 0.26,
                      child: _StampLabel(
                        text: 'PASSA',
                        color: Colors.red.shade400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StampLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _StampLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 3),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          color: color,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
        ),
      ),
    );
  }
}
