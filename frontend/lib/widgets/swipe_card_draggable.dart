import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

const double _kSpringStiffness = 180.0;
const double _kSpringDamping = 20.0;

class SwipeCardDraggable extends StatefulWidget {
  final EventModel event;
  // Callbacks carry the card's drag offset + rotation angle at the moment of
  // release so the stack can continue the animation from that exact position.
  final void Function(Offset offset, double angle)? onSwipeLeft;
  final void Function(Offset offset, double angle)? onSwipeRight;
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
    ).animate(_controller);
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
    setState(() => _dragOffset = Offset.zero);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _controller.stop();
    setState(() => _dragOffset += details.delta);
  }

  void _onPanEnd(DragEndDetails details, double screenWidth) {
    final vel = details.velocity.pixelsPerSecond;
    final absVx = vel.dx.abs();
    final absVy = vel.dy.abs();
    const double threshold = 500.0;

    final angle = (_dragOffset.dx / screenWidth) * 0.35;

    if (vel.dy < -threshold && absVy > absVx) {
      setState(() => _dragOffset = Offset.zero);
      widget.onSwipeUp?.call();
    } else if (vel.dx > threshold) {
      widget.onSwipeRight?.call(_dragOffset, angle);
    } else if (vel.dx < -threshold) {
      widget.onSwipeLeft?.call(_dragOffset, angle);
    } else {
      _snapBack();
    }
  }

  void _snapBack() {
    final from = _dragOffset;
    _snapAnimation = Tween<Offset>(
      begin: from,
      end: Offset.zero,
    ).animate(_controller);
    _controller.stop();
    _controller.value = 0.0;
    const spring = SpringDescription(
      mass: 1.0,
      stiffness: _kSpringStiffness,
      damping: _kSpringDamping,
    );
    _controller.animateWith(SpringSimulation(spring, 0.0, 1.0, 0.0));
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dx = _dragOffset.dx;
    final dy = _dragOffset.dy;
    final magnitude = _dragOffset.distance;

    final isUp = dy < 0 && dy.abs() > dx.abs();
    final isRight = dx > 0 && !isUp;
    final isLeft = dx < 0 && !isUp;

    final angle = (dx / screenSize.width) * 0.35;
    final overlayOpacity = (magnitude / (screenSize.width * 0.5)).clamp(
      0.0,
      0.4,
    );
    final overlayColor = isRight
        ? Colors.green.withValues(alpha: overlayOpacity)
        : isLeft
        ? Colors.red.withValues(alpha: overlayOpacity)
        : Colors.transparent;

    final likeOpacity = isRight
        ? ((magnitude - 50) / 150).clamp(0.0, 1.0)
        : 0.0;
    final nopeOpacity = isLeft ? ((magnitude - 50) / 150).clamp(0.0, 1.0) : 0.0;

    Color cardShadow = Colors.black;
    if (isRight) cardShadow = Colors.green.shade400;
    if (isLeft) cardShadow = Colors.red.shade400;

    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: (details) => _onPanEnd(details, screenSize.width),
      child: Transform.translate(
        offset: _dragOffset,
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            // Perspective entry: 0.001 is the standard Flutter depth cue for mobile cards
            ..setEntry(3, 2, 0.001)
            ..rotateZ(angle),
          child: Stack(
            children: [
              SwipeCard(event: widget.event, shadowColor: cardShadow),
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
                        text: 'PASSO',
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
