import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/utils/category_utils.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/ranking_provider.dart';
import 'ranking_model.dart';

// ── RankingsTab ───────────────────────────────────────────────────────────────

/// The rankings tab of [AlbumScreen].
///
/// Contains an inner [DefaultTabController] with three sub-tabs:
/// Global, Categoria, and Comarca.
class RankingsTab extends StatefulWidget {
  const RankingsTab({super.key});

  @override
  State<RankingsTab> createState() => _RankingsTabState();
}

class _RankingsTabState extends State<RankingsTab> {
  bool _initialLoadDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialLoadDone) return;
    _initialLoadDone = true;

    final provider = context.read<RankingProvider>();
    if (!provider.hasGlobalData) {
      // Mirror the BadgeProvider load guard pattern.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          provider.loadGlobal();
          provider.loadOptions();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: Colors.grey[400],
            indicatorColor: AppColors.primary,
            labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            unselectedLabelStyle: GoogleFonts.outfit(
              fontWeight: FontWeight.w400,
            ),
            tabs: [
              Tab(text: AppLocalizations.of(context)!.rankingGlobal),
              Tab(text: AppLocalizations.of(context)!.rankingCategoria),
              Tab(text: AppLocalizations.of(context)!.rankingComarca),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [_GlobalSubTab(), _CategoriaSubTab(), _ComarcaSubTab()],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-tab: Global ───────────────────────────────────────────────────────────

class _GlobalSubTab extends StatelessWidget {
  const _GlobalSubTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<RankingProvider>(
      builder: (_, provider, __) {
        final state = provider.globalState;

        if (state.isLoading && state.entries.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (state.error != null && state.entries.isEmpty) {
          return _ErrorView(
            message: state.error!,
            onRetry: provider.refreshGlobal,
          );
        }

        return _RankingLayout(
          entries: state.entries,
          userRanking: state.userRanking,
          hasMore: state.hasMore,
          isLoading: state.isLoading,
          onLoadMore: provider.loadMoreGlobal,
        );
      },
    );
  }
}

// ── Sub-tab: Categoria ────────────────────────────────────────────────────────

class _CategoriaSubTab extends StatelessWidget {
  const _CategoriaSubTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<RankingProvider>(
      builder: (_, provider, __) {
        final state = provider.categoriaState;
        final options = provider.options;
        final selected = provider.selectedCategoriaId;

        return Column(
          children: [
            // Filter chips
            if (options != null && options.categories.isNotEmpty)
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: options.categories.map((cat) {
                    final id = cat['id'] as int;
                    final rawName = (cat['nombre'] as String?) ?? '';
                    final name = rawName.isNotEmpty
                        ? translateCategoryName(
                            rawName,
                            Localizations.localeOf(context).languageCode,
                          )
                        : AppLocalizations.of(context)!.rankingCategoria;
                    final isSelected = id == selected;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(name),
                        selected: isSelected,
                        onSelected: (_) => provider.setSelectedCategoria(id),
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        checkmarkColor: AppColors.primary,
                        labelStyle: GoogleFonts.outfit(fontSize: 13),
                      ),
                    );
                  }).toList(),
                ),
              ),

            if (selected == null)
              Expanded(
                child: Center(
                  child: Text(
                    AppLocalizations.of(context)!.seleccionaCategoria,
                    style: GoogleFonts.outfit(color: Colors.grey[500]),
                  ),
                ),
              )
            else if (state.isLoading && state.entries.isEmpty)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (state.error != null && state.entries.isEmpty)
              Expanded(
                child: _ErrorView(
                  message: state.error!,
                  onRetry: provider.refreshCategoria,
                ),
              )
            else
              Expanded(
                child: _RankingLayout(
                  entries: state.entries,
                  userRanking: state.userRanking,
                  hasMore: state.hasMore,
                  isLoading: state.isLoading,
                  onLoadMore: provider.loadMoreCategoria,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Sub-tab: Comarca ──────────────────────────────────────────────────────────

class _ComarcaSubTab extends StatelessWidget {
  const _ComarcaSubTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<RankingProvider>(
      builder: (_, provider, __) {
        final state = provider.comarcaState;
        final options = provider.options;
        final selected = provider.selectedComarca;

        return Column(
          children: [
            // Comarca dropdown
            if (options != null && options.comarcas.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: DropdownButtonFormField<String>(
                  value: selected,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                  hint: Text(
                    AppLocalizations.of(context)!.seleccionaComarca,
                    style: GoogleFonts.outfit(
                      color: Colors.grey[500],
                      fontSize: 14,
                    ),
                  ),
                  items: options.comarcas.map((comarca) {
                    return DropdownMenuItem(
                      value: comarca,
                      child: Text(
                        comarca,
                        style: GoogleFonts.outfit(fontSize: 14),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      provider.setSelectedComarca(value);
                    }
                  },
                ),
              ),

            if (selected == null)
              Expanded(
                child: Center(
                  child: Text(
                    AppLocalizations.of(context)!.seleccionaComarca,
                    style: GoogleFonts.outfit(color: Colors.grey[500]),
                  ),
                ),
              )
            else if (state.isLoading && state.entries.isEmpty)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (state.error != null && state.entries.isEmpty)
              Expanded(
                child: _ErrorView(
                  message: state.error!,
                  onRetry: provider.refreshComarca,
                ),
              )
            else
              Expanded(
                child: _RankingLayout(
                  entries: state.entries,
                  userRanking: state.userRanking,
                  hasMore: state.hasMore,
                  isLoading: state.isLoading,
                  onLoadMore: provider.loadMoreComarca,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Shared ranking layout ─────────────────────────────────────────────────────

class _RankingLayout extends StatelessWidget {
  final List<RankingEntry> entries;
  final RankingEntry? userRanking;
  final bool hasMore;
  final bool isLoading;
  final VoidCallback onLoadMore;

  const _RankingLayout({
    required this.entries,
    required this.userRanking,
    required this.hasMore,
    required this.isLoading,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final top3 = entries.take(3).toList();
    final rest = entries.length > 3 ? entries.sublist(3) : <RankingEntry>[];

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _PodiumWidget(top3: top3, userRanking: userRanking),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate((_, i) {
                if (i == rest.length) {
                  // Load more button
                  if (!hasMore) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: OutlinedButton(
                      onPressed: isLoading ? null : onLoadMore,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : Text(
                              AppLocalizations.of(context)!.carregaMes,
                              style: GoogleFonts.outfit(
                                color: AppColors.primary,
                              ),
                            ),
                    ),
                  );
                }

                return _RankingListTile(entry: rest[i]);
              }, childCount: rest.length + 1),
            ),
            // Bottom padding so sticky card doesn't overlap last entry
            const SliverToBoxAdapter(child: SizedBox(height: 72)),
          ],
        ),

        // Sticky user position card
        if (userRanking != null)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _UserPositionCard(userRanking: userRanking!),
          ),
      ],
    );
  }
}

// ── Podium widget ─────────────────────────────────────────────────────────────

class _PodiumWidget extends StatelessWidget {
  final List<RankingEntry> top3;
  final RankingEntry? userRanking;

  const _PodiumWidget({required this.top3, this.userRanking});

  static const _medals = ['🥇', '🥈', '🥉'];

  @override
  Widget build(BuildContext context) {
    if (top3.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.senseDadesRanquing,
            style: GoogleFonts.outfit(color: Colors.grey[500]),
          ),
        ),
      );
    }

    // Order: rank-2, rank-1 (tallest centre), rank-3
    final ordered = <RankingEntry?>[];
    ordered.add(top3.length > 1 ? top3[1] : null); // 2nd
    ordered.add(top3.isNotEmpty ? top3[0] : null); // 1st (centre)
    ordered.add(top3.length > 2 ? top3[2] : null); // 3rd

    final heights = [80.0, 110.0, 60.0];
    final medals = [_medals[1], _medals[0], _medals[2]];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          final entry = ordered[i];
          if (entry == null) return const Expanded(child: SizedBox());

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(medals[i], style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 4),
                _AvatarWithFallback(
                  avatarUrl: entry.avatarUrl,
                  size: i == 1 ? 52 : 40,
                ),
                const SizedBox(height: 4),
                Text(
                  entry.username,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  AppLocalizations.of(context)!.scoreEsdeveniments(entry.score),
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Container(
                  height: heights[i],
                  decoration: BoxDecoration(
                    color: i == 1
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ── Ranking list tile ─────────────────────────────────────────────────────────

class _RankingListTile extends StatelessWidget {
  final RankingEntry entry;

  const _RankingListTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: entry.isCurrentUser
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: entry.isCurrentUser
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.3))
              : null,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  '#${entry.rank}',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey[600],
                  ),
                ),
              ),
              _AvatarWithFallback(avatarUrl: entry.avatarUrl, size: 36),
            ],
          ),
          title: Text(
            entry.username,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: entry.isCurrentUser
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          trailing: Text(
            AppLocalizations.of(context)!.scoreEsdeveniments(entry.score),
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sticky user position card ─────────────────────────────────────────────────

class _UserPositionCard extends StatelessWidget {
  final RankingEntry userRanking;

  const _UserPositionCard({required this.userRanking});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: userRanking.isCurrentUser
              ? Border(top: BorderSide(color: AppColors.primary, width: 2))
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Text(
              '#${userRanking.rank}',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            _AvatarWithFallback(avatarUrl: userRanking.avatarUrl, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                userRanking.username,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              AppLocalizations.of(
                context,
              )!.scoreEsdeveniments(userRanking.score),
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Avatar with fallback icon ─────────────────────────────────────────────────

class _AvatarWithFallback extends StatelessWidget {
  final String? avatarUrl;
  final double size;

  const _AvatarWithFallback({this.avatarUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundImage: NetworkImage(avatarUrl!),
        backgroundColor: Colors.grey[200],
      );
    }
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
      child: Icon(Icons.person, size: size * 0.55, color: AppColors.primary),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events_outlined, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(
            message,
            style: GoogleFonts.outfit(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              AppLocalizations.of(context)!.reintenta,
              style: GoogleFonts.outfit(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
