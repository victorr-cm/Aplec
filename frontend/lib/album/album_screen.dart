import 'package:flutter/material.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/utils/constants.dart';
import 'map_tab.dart';
import 'badges_tab.dart';
import 'rankings_tab.dart';

/// The Album screen — a thin three-tab shell.
///
/// Each tab is an independent widget in its own file:
/// - [MapTab]      — Catalonia comarca map
/// - [BadgesTab]   — Badge grid with specials section
/// - [RankingsTab] — Global / Categoria / Comarca sub-tabs
///
/// All per-tab data loading is handled inside each tab widget.
class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.grey[400],
                indicatorColor: AppColors.primary,
                tabs: [
                  Tab(icon: const Icon(Icons.map_outlined), text: l10n.tabMapa),
                  Tab(
                    icon: const Icon(Icons.auto_awesome_outlined),
                    text: l10n.albumTabInsignies,
                  ),
                  Tab(
                    icon: const Icon(Icons.emoji_events_outlined),
                    text: l10n.albumTabRankings,
                  ),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  // Disable inner swipe so the outer MainScreen PageView
                  // swipe guard (index 3) remains the sole gesture owner.
                  physics: NeverScrollableScrollPhysics(),
                  children: [MapTab(), BadgesTab(), RankingsTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
