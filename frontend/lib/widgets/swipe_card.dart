import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/utils/constants.dart';

class SwipeCard extends StatefulWidget {
  final EventModel event;

  const SwipeCard({super.key, required this.event});

  @override
  State<SwipeCard> createState() => _SwipeCardState();
}

class _SwipeCardState extends State<SwipeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pillController;
  late final Animation<double> _pillOffset;
  Timer? _pillTimer;

  @override
  void initState() {
    super.initState();
    _pillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pillOffset = Tween<double>(begin: 0, end: -6).animate(
      CurvedAnimation(parent: _pillController, curve: Curves.easeInOut),
    );
    _pillTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) _pillController.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _pillTimer?.cancel();
    _pillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.70;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildImage(),
            _buildGradientOverlay(),
            _buildCategoryChip(),
            _buildPriceBadge(),
            _buildEventInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (widget.event.imageUrl.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: const Center(
          child: Icon(
            Icons.image_not_supported,
            size: 64,
            color: Colors.white54,
          ),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: widget.event.imageUrl,
      fit: BoxFit.cover,
      errorWidget: (context, url, error) => Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: const Center(
          child: Icon(
            Icons.image_not_supported,
            size: 64,
            color: Colors.white54,
          ),
        ),
      ),
    );
  }

  Widget _buildGradientOverlay() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.4, 1.0],
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.75)],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip() {
    if (widget.event.category.isEmpty) return const SizedBox.shrink();
    return Positioned(
      top: 16,
      left: 16,
      child: _Chip(
        label: widget.event.category,
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Widget _buildPriceBadge() {
    final String? label;
    final Color color;
    if (widget.event.isFree) {
      label = 'Gratuït';
      color = Colors.green.shade600;
    } else if (widget.event.price > 0) {
      final priceStr =
          widget.event.price == widget.event.price.truncateToDouble()
          ? '${widget.event.price.toInt()}€'
          : '${widget.event.price.toStringAsFixed(1)}€';
      label = priceStr;
      color = AppColors.accent1;
    } else {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: 16,
      right: 16,
      child: _Chip(label: label, backgroundColor: color),
    );
  }

  Widget _buildHandlePill() {
    return Positioned(
      bottom: 118,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: _pillOffset,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, _pillOffset.value),
          child: child,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white38),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.keyboard_arrow_up,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  'Més detalls',
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventInfo() {
    final locationText = [
      if (widget.event.address != null && widget.event.address!.isNotEmpty)
        widget.event.address!,
      if (widget.event.location.isNotEmpty)
        widget.event.location,
    ].join(', ');

    return Positioned(
      bottom: 24,
      left: 20,
      right: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(child: _buildHandlePill()),
          const SizedBox(height: 10),
          Text(
            widget.event.title,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.event.date,
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (locationText.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    locationText,
                    style: GoogleFonts.outfit(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color backgroundColor;

  const _Chip({required this.label, required this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
