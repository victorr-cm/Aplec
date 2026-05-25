import 'package:flutter/material.dart';

import '../utils/category_utils.dart';
import '../utils/constants.dart';

class CategoryPickerWidget extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final List<int> selectedCategoryIds;
  final void Function(List<int> categoryIds) onChanged;

  const CategoryPickerWidget({
    super.key,
    required this.categories,
    required this.selectedCategoryIds,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: categories.map((cat) {
        final id = cat['id'] as int;
        final rawName = (cat['nombre'] ?? cat['name'] ?? '').toString();
        final displayName = translateCategoryName(rawName, locale);
        final isSelected = selectedCategoryIds.contains(id);

        return FilterChip(
          label: Text(
            displayName,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? AppColors.primary : Colors.black87,
            ),
          ),
          selected: isSelected,
          onSelected: (selected) {
            final updated = List<int>.from(selectedCategoryIds);
            if (selected) {
              updated.add(id);
            } else {
              updated.remove(id);
            }
            onChanged(updated);
          },
          backgroundColor: Colors.grey.shade100,
          selectedColor: AppColors.primary.withValues(alpha: 0.12),
          checkmarkColor: AppColors.primary,
          side: BorderSide(
            color: isSelected ? AppColors.primary : Colors.grey.shade300,
            width: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }).toList(),
    );
  }
}
