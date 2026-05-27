import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/utils/constants.dart';

class SwipeCard extends StatelessWidget {
  final EventModel event;
  final Color? shadowColor;

  const SwipeCard({super.key, required this.event, this.shadowColor});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.70;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (shadowColor ?? Colors.black).withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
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
      ),
    );
  }

  Widget _buildImage() {
    if (event.imageUrl.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      );
    }
    return CachedNetworkImage(
      imageUrl: event.imageUrl,
      fit: BoxFit.cover,
      errorWidget: (context, url, error) {
        if (kDebugMode) debugPrint('SwipeCard image error [$url]: $error');
        return Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        );
      },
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
    if (event.category.isEmpty) return const SizedBox.shrink();
    return Positioned(
      top: 16,
      left: 16,
      child: _Chip(label: event.category, backgroundColor: AppColors.primary),
    );
  }

  Widget _buildPriceBadge() {
    final String? label;
    final Color color;
    if (event.isFree) {
      label = 'Gratuït';
      color = Colors.green.shade600;
    } else if (event.price > 0) {
      final priceStr = event.price == event.price.truncateToDouble()
          ? '${event.price.toInt()}€'
          : '${event.price.toStringAsFixed(1)}€';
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

  Widget _buildEventInfo() {
    final geo = (event.comarca?.isNotEmpty == true)
        ? event.comarca!
        : event.location;
    final locationText = [
      if (event.address != null && event.address!.isNotEmpty) event.address!,
      if (geo.isNotEmpty) geo,
    ].join(', ');

    return Positioned(
      bottom: 24,
      left: 20,
      right: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Text(
            event.title,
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
                  event.date,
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
