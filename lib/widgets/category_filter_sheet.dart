import 'package:flutter/material.dart';

import '../models/food_category.dart';

/// Hoja inferior para elegir una o más categorías visibles.
class CategoryFilterSheet extends StatefulWidget {
  const CategoryFilterSheet({
    super.key,
    required this.selected,
  });

  final Set<FoodCategory> selected;

  static Future<Set<FoodCategory>?> show(
    BuildContext context, {
    required Set<FoodCategory> selected,
  }) {
    return showModalBottomSheet<Set<FoodCategory>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CategoryFilterSheet(selected: selected),
    );
  }

  @override
  State<CategoryFilterSheet> createState() => _CategoryFilterSheetState();
}

class _CategoryFilterSheetState extends State<CategoryFilterSheet> {
  late final Set<FoodCategory> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<FoodCategory>.of(widget.selected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Filtrar por categoría',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Elegí una o más categorías. El filtro se aplica a Todos, '
                'Faltantes y En stock.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in FoodCategory.values)
                    FilterChip(
                      label: Text('${category.emoji} ${category.label}'),
                      selected: _selected.contains(category),
                      showCheckmark: false,
                      onSelected: (isSelected) {
                        setState(() {
                          if (isSelected) {
                            _selected.add(category);
                          } else {
                            _selected.remove(category);
                          }
                        });
                      },
                      labelStyle: TextStyle(
                        fontWeight: _selected.contains(category)
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _selected.contains(category)
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                      selectedColor: scheme.primaryContainer,
                      backgroundColor: scheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      side: BorderSide(
                        color: _selected.contains(category)
                            ? Colors.transparent
                            : scheme.outlineVariant.withValues(alpha: 0.7),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(
                        <FoodCategory>{},
                      ),
                      child: const Text('Quitar filtro'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(
                        Set<FoodCategory>.of(_selected),
                      ),
                      child: const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
