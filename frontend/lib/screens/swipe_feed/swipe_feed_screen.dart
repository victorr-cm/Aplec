import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/widgets/swipe_card_stack.dart';
import 'package:aplec/widgets/event_image_placeholder.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';

class SwipeFeedScreen extends StatefulWidget {
  const SwipeFeedScreen({super.key});

  @override
  State<SwipeFeedScreen> createState() => _SwipeFeedScreenState();
}

class _SwipeFeedScreenState extends State<SwipeFeedScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  OverlayEntry? _detailOverlay;
  final GlobalKey _topCardKey = GlobalKey();
  final GlobalKey<SwipeCardStackState> _stackKey =
      GlobalKey<SwipeCardStackState>();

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
  void dispose() {
    _detailOverlay?.remove();
    super.dispose();
  }

  Rect? _getCardRect() {
    final box = _topCardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final pos = box.localToGlobal(Offset.zero);
    return Rect.fromLTWH(pos.dx, pos.dy, box.size.width, box.size.height);
  }

  void _openDetail(EventModel event) {
    _detailOverlay?.remove();
    final cardRect = _getCardRect();
    _detailOverlay = OverlayEntry(
      builder: (_) => _SwipeDetailOverlay(
        event: event,
        initialCardRect: cardRect,
        onClose: _closeDetail,
        onLike: () {
          _closeDetail();
          context.read<SwipeProvider>().swipe('like');
        },
        onDislike: () {
          _closeDetail();
          context.read<SwipeProvider>().swipe('dislike');
        },
      ),
    );
    Overlay.of(context).insert(_detailOverlay!);
  }

  void _closeDetail() {
    _detailOverlay?.remove();
    _detailOverlay = null;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.descobrir,
          style: GoogleFonts.outfit(
            color: AppColors.primary,
            fontWeight: FontWeight.w900,
            fontSize: 24,
            letterSpacing: -1,
          ),
        ),
      ),
      body: Consumer<SwipeProvider>(
        builder: (context, provider, _) {
          switch (provider.state) {
            case SwipeFeedState.loading:
              return const Center(child: CircularProgressIndicator());
            case SwipeFeedState.error:
              return Center(
                child: _ErrorView(
                  message: provider.error,
                  onRetry: () => context.read<SwipeProvider>().loadFeed(),
                ),
              );
            case SwipeFeedState.empty:
              return Center(
                child: _EmptyView(
                  onRetry: () => context.read<SwipeProvider>().loadFeed(),
                ),
              );
            default:
              return _buildLoadedLayout(context, provider);
          }
        },
      ),
    );
  }

  Widget _buildLoadedLayout(BuildContext context, SwipeProvider provider) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SwipeCardStack(
              key: _stackKey,
              events: provider.events,
              topCardKey: _topCardKey,
              onSwipeLeft: () => provider.swipe('dislike'),
              onSwipeRight: () => provider.swipe('like'),
              onSwipeUp: _openDetail,
            ),
          ),
        ),
        const _SwipePill(),
        _ActionButtons(
          onDislike: () => _stackKey.currentState?.triggerSwipe(-1),
          onLike: () => _stackKey.currentState?.triggerSwipe(1),
        ),
        SizedBox(height: bottomPadding + 16),
      ],
    );
  }
}

// ── Swipe Hint ────────────────────────────────────────────────────────────────

class _SwipePill extends StatefulWidget {
  const _SwipePill();

  @override
  State<_SwipePill> createState() => _SwipePillState();
}

class _SwipePillState extends State<_SwipePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.8),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.keyboard_arrow_up,
                color: Colors.grey.shade400,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                AppLocalizations.of(context)!.mesDetalls,
                style: GoogleFonts.outfit(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Action Buttons ────────────────────────────────────────────────────────────

class _ActionButtons extends StatelessWidget {
  final VoidCallback onDislike;
  final VoidCallback onLike;

  const _ActionButtons({required this.onDislike, required this.onLike});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          label: AppLocalizations.of(context)!.noMagrada,
          button: true,
          child: _AnimatedActionButton(
            onTap: onDislike,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.shade400, width: 2),
                color: Colors.white,
              ),
              child: Icon(Icons.close, color: Colors.red.shade400, size: 30),
            ),
          ),
        ),
        const SizedBox(width: 48),
        Semantics(
          label: AppLocalizations.of(context)!.magrada,
          button: true,
          child: _AnimatedActionButton(
            onTap: onLike,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 30),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedActionButton extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _AnimatedActionButton({required this.onTap, required this.child});

  @override
  State<_AnimatedActionButton> createState() => _AnimatedActionButtonState();
}

class _AnimatedActionButtonState extends State<_AnimatedActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.88,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) async {
        await _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

// ── Detail Overlay ────────────────────────────────────────────────────────────

class _SwipeDetailOverlay extends StatefulWidget {
  final EventModel event;
  final Rect? initialCardRect;
  final VoidCallback onClose;
  final VoidCallback onLike;
  final VoidCallback onDislike;

  const _SwipeDetailOverlay({
    required this.event,
    this.initialCardRect,
    required this.onClose,
    required this.onLike,
    required this.onDislike,
  });

  @override
  State<_SwipeDetailOverlay> createState() => _SwipeDetailOverlayState();
}

class _SwipeDetailOverlayState extends State<_SwipeDetailOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _expandController;
  late final AnimationController _contentController;
  EventModel? _fullEvent;

  late Animation<double> _expandProgress;
  late Animation<double> _contentFade;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _expandProgress = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOut,
    );
    _contentFade = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeIn,
    );

    _expandController.forward().then((_) => _contentController.forward());
    _fetchFullEvent();
  }

  void _fetchFullEvent() async {
    final provider = context.read<EventProvider>();
    final full = await provider.getEventById(widget.event.id);
    if (mounted && full != null) {
      setState(() => _fullEvent = full);
    }
  }

  Future<void> _dismiss() async {
    _contentController.reverse();
    await _expandController.reverse();
    widget.onClose();
  }

  @override
  void dispose() {
    _expandController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  EventModel get _displayEvent => _fullEvent ?? widget.event;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final fullRect = Rect.fromLTWH(0, 0, screenSize.width, screenSize.height);
    final cardRect = widget.initialCardRect ?? fullRect;

    return AnimatedBuilder(
      animation: _expandProgress,
      builder: (context, child) {
        final t = _expandProgress.value;
        final left = _lerp(cardRect.left, fullRect.left, t);
        final top = _lerp(cardRect.top, fullRect.top, t);
        final width = _lerp(cardRect.width, fullRect.width, t);
        final height = _lerp(cardRect.height, fullRect.height, t);
        final radius = _lerp(20.0, 0.0, t);

        return Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Material(
              color: Colors.white,
              child: Semantics(
                container: true,
                label: AppLocalizations.of(context)!.detallEvent,
                child: child,
              ),
            ),
          ),
        );
      },
      child: FadeTransition(
        opacity: _contentFade,
        child: Stack(
          children: [
            // Background image
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.of(context).size.height * 0.40,
              child: _buildTopImage(),
            ),
            // Sheet
            Positioned.fill(
              child: DraggableScrollableSheet(
                initialChildSize: 0.58,
                minChildSize: 0.45,
                maxChildSize: 1.0,
                snap: true,
                snapSizes: const [0.58, 1.0],
                builder: (context, scrollController) {
                  return NotificationListener<DraggableScrollableNotification>(
                    onNotification: (notification) {
                      if (notification.extent <= 0.46) {
                        _dismiss();
                      }
                      return true;
                    },
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                        children: [
                          _buildSheetHandle(),
                          const SizedBox(height: 16),
                          _buildTitle(),
                          const SizedBox(height: 12),
                          _buildBadgeRow(),
                          const SizedBox(height: 20),
                          _buildInfoRows(),
                          const SizedBox(height: 20),
                          _buildDescription(),
                          const SizedBox(height: 28),
                          _buildFooterButtons(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            // Close button
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 12,
              child: SafeArea(
                child: Material(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _dismiss,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.close, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  Widget _buildTopImage() {
    final imageUrl = widget.event.imageUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const EventImagePlaceholder(),
              )
            : const EventImagePlaceholder(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.4, 1.0],
              colors: [Colors.transparent, Colors.black45],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSheetHandle() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      _displayEvent.title,
      style: GoogleFonts.outfit(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        height: 1.2,
      ),
    );
  }

  Widget _buildBadgeRow() {
    final l10n = AppLocalizations.of(context)!;
    final priceLabel = _displayEvent.isFree
        ? l10n.gratuit
        : _displayEvent.price > 0
        ? '${_displayEvent.price.toStringAsFixed(_displayEvent.price == _displayEvent.price.truncateToDouble() ? 0 : 1)}€'
        : null;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_displayEvent.category.isNotEmpty)
          _DetailChip(label: _displayEvent.category, color: AppColors.primary),
        if (priceLabel != null)
          _DetailChip(
            label: priceLabel,
            color: _displayEvent.isFree
                ? Colors.green.shade600
                : AppColors.accent1,
          ),
      ],
    );
  }

  Widget _buildInfoRows() {
    final location = [
      if (_displayEvent.address != null && _displayEvent.address!.isNotEmpty)
        _displayEvent.address!,
      _displayEvent.location,
    ].join(', ');

    return Column(
      children: [
        _DetailInfoRow(icon: Icons.calendar_today, value: _displayEvent.date),
        const SizedBox(height: 12),
        _DetailInfoRow(icon: Icons.location_on, value: location),
        if (_displayEvent.schedule != null &&
            _displayEvent.schedule!.isNotEmpty) ...[
          const SizedBox(height: 12),
          _DetailInfoRow(
            icon: Icons.access_time,
            value: _displayEvent.schedule!,
          ),
        ],
      ],
    );
  }

  Widget _buildDescription() {
    final desc = _displayEvent.description;
    if (desc == null || desc.isEmpty) {
      if (_fullEvent == null) {
        return _DescriptionShimmer();
      }
      return const SizedBox.shrink();
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Column(
        key: ValueKey(desc),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.informacioEvent,
            style: GoogleFonts.outfit(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            style: GoogleFonts.outfit(
              fontSize: 15,
              color: Colors.black87,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterButtons() {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Semantics(
          label: l10n.noMagrada,
          button: true,
          child: OutlinedButton.icon(
            onPressed: widget.onDislike,
            icon: Icon(Icons.close, color: Colors.red.shade400),
            label: Text(
              l10n.descarta,
              style: GoogleFonts.outfit(color: Colors.red.shade400),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.red.shade400),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            label: l10n.magrada,
            button: true,
            child: FilledButton.icon(
              onPressed: widget.onLike,
              icon: const Icon(Icons.favorite, color: Colors.white),
              label: Text(
                l10n.magrada,
                style: GoogleFonts.outfit(color: Colors.white),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Detail sub-widgets ────────────────────────────────────────────────────────

class _DetailChip extends StatelessWidget {
  final String label;
  final Color color;

  const _DetailChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  final IconData icon;
  final String value;

  const _DetailInfoRow({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.outfit(fontSize: 15, color: Colors.black87),
          ),
        ),
      ],
    );
  }
}

class _DescriptionShimmer extends StatefulWidget {
  @override
  State<_DescriptionShimmer> createState() => _DescriptionShimmerState();
}

class _DescriptionShimmerState extends State<_DescriptionShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.3, end: 0.8).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final width in [1.0, 0.85, 0.92, 0.60])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                height: 14,
                width: MediaQuery.of(context).size.width * width,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300.withValues(alpha: _opacity.value),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Empty / Error views ───────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  final VoidCallback onRetry;

  const _EmptyView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.event_busy_outlined, size: 72, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          l10n.noHiHaEsdeveniments,
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.tornaMesTard,
          style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[400]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.actualitzar),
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
  final String? message;

  const _ErrorView({required this.onRetry, this.message});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_outlined, size: 72, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            l10n.noHanPogutCarregar,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.comproxaConnexio,
            style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                message!,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.reintenta),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
