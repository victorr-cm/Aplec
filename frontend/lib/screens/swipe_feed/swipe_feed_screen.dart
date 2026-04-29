import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/widgets/swipe_card_stack.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';

class SwipeFeedScreen extends StatefulWidget {
  const SwipeFeedScreen({super.key});

  @override
  State<SwipeFeedScreen> createState() => _SwipeFeedScreenState();
}

class _SwipeFeedScreenState extends State<SwipeFeedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<SwipeProvider>();
      if (provider.state == SwipeFeedState.initial) {
        provider.loadFeed();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Descobrir',
          style: GoogleFonts.outfit(
            color: AppColors.primary,
            fontWeight: FontWeight.w900,
            fontSize: 24,
            letterSpacing: -1,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Consumer<SwipeProvider>(
            builder: (context, provider, _) {
              switch (provider.state) {
                case SwipeFeedState.loading:
                  return const CircularProgressIndicator();
                case SwipeFeedState.error:
                  return _ErrorView(
                    onRetry: () => context.read<SwipeProvider>().loadFeed(),
                  );
                case SwipeFeedState.empty:
                  return _EmptyView(
                    onRetry: () => context.read<SwipeProvider>().loadFeed(),
                  );
                default:
                  return SwipeCardStack(
                    events: provider.events,
                    onSwipeLeft: () => provider.swipe('dislike'),
                    onSwipeRight: () => provider.swipe('like'),
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onRetry;

  const _EmptyView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.event_busy_outlined, size: 72, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          'No hi ha més esdeveniments per ara',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Torna més tard per descobrir nous esdeveniments',
          style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[400]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Actualitzar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi_off_outlined, size: 72, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          'No s\'han pogut carregar els esdeveniments',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Comprova la connexió i torna-ho a intentar',
          style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[400]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Reintenta'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }
}
