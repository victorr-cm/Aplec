import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/api_service_filtros.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

class EditProfileInterestsScreen extends StatefulWidget {
  final AuthService? authService;
  final ApiServiceFiltros? filtrosService;

  const EditProfileInterestsScreen({
    super.key,
    this.authService,
    this.filtrosService,
  });

  @override
  State<EditProfileInterestsScreen> createState() =>
      _EditProfileInterestsScreenState();
}

class _EditProfileInterestsScreenState
    extends State<EditProfileInterestsScreen> {
  late final AuthService _authService;
  late final ApiServiceFiltros _filtrosService;

  bool _isLoading = true;
  bool _isSaving = false;
  List<Map<String, dynamic>> _allCategories = [];
  Set<int> _selectedIds = {};
  Set<int> _initialIds = {};

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _filtrosService = widget.filtrosService ?? ApiServiceFiltros();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final categoriesList = await _filtrosService.getCategorias();
      final userGustos = await _authService.getUserGustos();

      setState(() {
        _allCategories = categoriesList
            .map((c) => Map<String, dynamic>.from(c))
            .toList();
        _selectedIds = Set<int>.from(userGustos);
        _initialIds = Set<int>.from(userGustos);
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Error al cargar las categorías. Inténtalo de nuevo.',
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  bool _hasChanges() {
    if (_selectedIds.length != _initialIds.length) return true;
    return !_selectedIds.containsAll(_initialIds);
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges()) return true;

    final l10n = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          l10n.descartarCanvisTitol,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          l10n.descartarCanvisMissatge,
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.continuaEditant),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.surt),
          ),
        ],
      ),
    );

    return discard ?? false;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isSaving = true;
    });

    try {
      final result = await _authService.updateUserGustos(_selectedIds.toList());

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.perfilActualitzat,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop();
      } else {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? l10n.errorDesarCanvis),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorDesarCanvis),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_hasChanges(),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            l10n.seccioInteressos,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black87,
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selecciona tus intereses culturales preferidos para personalizar tu feed.',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _allCategories.map((cat) {
                              final id = cat['id'] as int;
                              final name =
                                  cat['nombre'] ?? cat['name'] ?? 'Categoría';
                              final isSelected = _selectedIds.contains(id);

                              return FilterChip(
                                label: Text(
                                  name,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.black87,
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedIds.add(id);
                                    } else {
                                      _selectedIds.remove(id);
                                    }
                                  });
                                },
                                backgroundColor: Colors.grey.shade100,
                                selectedColor: AppColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                                checkmarkColor: AppColors.primary,
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.grey.shade300,
                                  width: 1,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  l10n.desaCanvis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Outfit',
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
