import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notification_provider.dart';
import '../models/notification_model.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

/// Icono de campana con badge de notificaciones y panel desplegable.
/// Se integra en el header del HomeScreen.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnim;

  bool _didShake = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _shakeAnim = TweenSequence<double>(
      [
        TweenSequenceItem(tween: Tween(begin: 0, end: 0.12), weight: 1),
        TweenSequenceItem(tween: Tween(begin: 0.12, end: -0.12), weight: 1),
        TweenSequenceItem(tween: Tween(begin: -0.12, end: 0.10), weight: 1),
        TweenSequenceItem(tween: Tween(begin: 0.10, end: -0.08), weight: 1),
        TweenSequenceItem(tween: Tween(begin: -0.08, end: 0), weight: 1),
      ],
    ).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _maybeShake(bool hasNew) {
    if (hasNew && !_didShake) {
      _didShake = true;
      _shakeController.forward(from: 0);
    } else if (!hasNew) {
      _didShake = false;
    }
  }

  void _openPanel(BuildContext context) {
    context.read<NotificationProvider>().markAllSeen();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationPanel(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, _) {
        _maybeShake(provider.hasNew);

        return GestureDetector(
          onTap: () => _openPanel(context),
          child: AnimatedBuilder(
            animation: _shakeAnim,
            builder: (_, child) =>
                Transform.rotate(angle: _shakeAnim.value, child: child),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  provider.unreadCount > 0
                      ? Icons.notifications
                      : Icons.notifications_none_outlined,
                  size: 28,
                  color: provider.hasNew ? AppColors.primary : Colors.black87,
                ),
                if (provider.unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: AnimatedScale(
                      scale: provider.unreadCount > 0 ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.elasticOut,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: provider.hasNew ? Colors.red : Colors.grey,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          provider.unreadCount > 9
                              ? '9+'
                              : '${provider.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Panel de notificaciones (BottomSheet)
// ─────────────────────────────────────────────────────────────────────────────

class NotificationPanel extends StatelessWidget {
  const NotificationPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.notificacions,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          fontFamily: 'Outfit',
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          context.read<NotificationProvider>().refresh(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l10n.actualitzar),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Body
              Expanded(
                child: Consumer<NotificationProvider>(
                  builder: (context, provider, _) {
                    if (provider.notifications.isEmpty) {
                      return const _EmptyState();
                    }
                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: provider.notifications.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final notif = provider.notifications[index];
                        return _NotificationCard(notification: notif);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Tarjeta de notificación genérica
// ─────────────────────────────────────────────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  const _NotificationCard({required this.notification});

  String _formatTime(DateTime? dt, AppLocalizations l10n) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return l10n.araMateix;
    if (diff.inMinutes < 60) return l10n.faMinuts(diff.inMinutes);
    if (diff.inHours < 24) return l10n.faHores(diff.inHours);
    return l10n.faDies(diff.inDays);
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'solicitud':
        return Icons.person_add_alt_1;
      case 'recordatorio':
        return Icons.event_available;
      case 'decision':
        return Icons.gavel;
      case 'chat':
        return Icons.chat_bubble_outline;
      case 'inactividad':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              child: Icon(
                _getIconForType(notification.type),
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.message,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (notification.createdAt != null)
                    Text(
                      _formatTime(notification.createdAt, l10n),
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            if (!notification.isRead)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 4),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Estado vacío
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            l10n.sinNotificaciones,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.aquiApareixeranNotificacions,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
