import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';
import 'join_by_code_dialog.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  void _showJoinByCodeDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => JoinByCodeDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add_rounded),
            onPressed: _showJoinByCodeDialog,
            tooltip: l10n.unirsPerCodi,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.explore_outlined,
                size: 80,
                color: AppColors.primary.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.descobrir,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Outfit',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: OutlinedButton.icon(
                  onPressed: _showJoinByCodeDialog,
                  icon: const Icon(Icons.tag_rounded),
                  label: Text(l10n.unirsPerCodi),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                    minimumSize: const Size(double.infinity, 44),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.proxImament,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[500],
                  fontFamily: 'Outfit',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
