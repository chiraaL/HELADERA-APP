import 'package:flutter/material.dart';

import '../models/food_category.dart';
import '../models/food_emoji.dart';
import '../models/grocery_item.dart';
import 'stock_toggle.dart';

/// Datos devueltos por el formulario de alimento.
@immutable
class FoodFormResult {
  const FoodFormResult({
    required this.name,
    required this.category,
    required this.inStock,
    required this.emoji,
  });

  final String name;
  final FoodCategory category;
  final bool inStock;
  final String emoji;
}

/// Hoja inferior para agregar un alimento nuevo o editar uno existente.
class FoodFormSheet extends StatefulWidget {
  const FoodFormSheet({
    super.key,
    this.initialItem,
    this.initialInStock = true,
    this.takenNames = const <String>{},
  });

  final GroceryItem? initialItem;

  /// Estado inicial para un alimento nuevo. En Faltantes conviene arrancar en
  /// "No hay"; en el resto de las pestañas, en "Hay".
  final bool initialInStock;

  /// Nombres ya usados (en minúsculas) para validar duplicados.
  final Set<String> takenNames;

  static Future<FoodFormResult?> show(
    BuildContext context, {
    GroceryItem? initialItem,
    bool initialInStock = true,
    Set<String> takenNames = const <String>{},
  }) {
    return showModalBottomSheet<FoodFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FoodFormSheet(
        initialItem: initialItem,
        initialInStock: initialInStock,
        takenNames: takenNames,
      ),
    );
  }

  @override
  State<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends State<FoodFormSheet> {
  late final TextEditingController _nameController;
  late FoodCategory _category;
  late bool _inStock;
  late String _emoji;
  String? _nameError;

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _category = initial?.category ?? FoodCategory.refrigerados;
    _inStock = initial?.inStock ?? widget.initialInStock;
    final initialEmoji = initial?.emoji.trim() ?? '';
    _emoji = initialEmoji.isEmpty ? _category.emoji : initialEmoji;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Escribí el nombre del alimento.');
      return;
    }
    if (widget.takenNames.contains(name.toLowerCase())) {
      setState(() => _nameError = 'Ya tenés un alimento con ese nombre.');
      return;
    }

    Navigator.of(context).pop(
      FoodFormResult(
        name: name,
        category: _category,
        inStock: _inStock,
        emoji: _emoji,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Center(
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
                  _isEditing ? 'Editar alimento' : 'Agregar alimento',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isEditing
                      ? 'Actualizá el nombre, la categoría, el ícono o si hay.'
                      : 'Sumá un producto a tu heladera.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_nameError != null) {
                      setState(() => _nameError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej: Leche entera',
                    errorText: _nameError,
                    counterText: '',
                    filled: true,
                    fillColor:
                        scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: scheme.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Categoría',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in FoodCategory.values)
                      ChoiceChip(
                        label: Text('${category.emoji}  ${category.label}'),
                        selected: _category == category,
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          if (_emoji == _category.emoji) {
                            _emoji = category.emoji;
                          }
                          _category = category;
                        }),
                        labelStyle: TextStyle(
                          fontWeight: _category == category
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _category == category
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        selectedColor: scheme.primaryContainer,
                        backgroundColor: scheme.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        side: BorderSide(
                          color: _category == category
                              ? Colors.transparent
                              : scheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Ícono',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        _emoji,
                        style: const TextStyle(fontSize: 34, height: 1),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Elegí el emoji que se va a ver en grande en la tarjeta.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final emoji in FoodEmoji.choices)
                      _EmojiOption(
                        emoji: emoji,
                        selected: _emoji == emoji,
                        onTap: () => setState(() => _emoji = emoji),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Material(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Row(
                      children: [
                        Icon(
                          _inStock
                              ? Icons.inventory_2_outlined
                              : Icons.shopping_basket_outlined,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _inStock ? 'Hay en la heladera' : 'No hay',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _inStock
                                    ? 'Aparece en la pestaña En stock.'
                                    : 'Aparece en Faltantes para comprarlo.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StockToggle(
                          inStock: _inStock,
                          tooltip: 'Cambiar estado del alimento',
                          onChanged: (value) =>
                              setState(() => _inStock = value),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _submit,
                  child: Text(
                    _isEditing ? 'Guardar cambios' : 'Agregar a la lista',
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

class _EmojiOption extends StatelessWidget {
  const _EmojiOption({
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = FoodEmoji.labelFor(emoji);
    return Tooltip(
      message: label.isEmpty ? 'Elegir emoji $emoji' : 'Elegir $label ($emoji)',
      child: Semantics(
        button: true,
        selected: selected,
        label: label.isEmpty ? 'Emoji $emoji' : 'Emoji $label',
        child: Material(
          color: selected
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? scheme.primary : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 22, height: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
