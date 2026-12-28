import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/domain/category_colors.dart';
import '../../../categories/domain/category_icons.dart';
import '../../../categories/presentation/category_provider.dart';

class CategoryPicker extends ConsumerWidget {
  final String label;
  final String type;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  const CategoryPicker({
    super.key,
    required this.label,
    required this.type,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider(type));

    return categoriesAsync.when(
      loading: () {
        return InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.category_outlined),
          ),
          child: const SizedBox(
            height: 24,
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            ),
          ),
        );
      },
      error: (error, stackTrace) {
        return InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.category_outlined),
            errorText: 'Gagal memuat kategori',
          ),
          child: Text(
            error.toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        );
      },
      data: (categories) {
        if (categories.isEmpty) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Icons.category_outlined),
            ),
            child: const Text('Belum ada kategori'),
          );
        }

        final selectedCategory = categories
            .where((category) => category.id == selectedId)
            .firstOrNull;

        return DropdownButtonFormField<String>(
          value: selectedCategory?.id,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: selectedCategory == null
                ? const Icon(Icons.category_outlined)
                : Icon(
              CategoryIcons.fromName(selectedCategory.icon),
              color: CategoryColors.fromValue(
                selectedCategory.color,
              ),
            ),
          ),
          items: categories.map((category) {
            final categoryColor = CategoryColors.fromValue(
              category.color,
            );

            return DropdownMenuItem<String>(
              value: category.id,
              child: Row(
                children: [
                  Icon(
                    CategoryIcons.fromName(category.icon),
                    size: 18,
                    color: categoryColor,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      category.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        );
      },
    );
  }
}