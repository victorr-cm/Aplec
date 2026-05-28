import 'package:flutter/material.dart';
import '../utils/constants.dart';

class EventImagePlaceholder extends StatelessWidget {
  const EventImagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: const Center(
        child: Icon(Icons.event_rounded, color: Colors.white, size: 48),
      ),
    );
  }
}
