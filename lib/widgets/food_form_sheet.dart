import 'package:flutter/material.dart';

import '../models/food_category.dart';
import '../models/grocery_item.dart';
import 'quantity_stepper.dart';

/// Datos devueltos por el formulario de alimento.
@immutable
class FoodFormResult {
  const FoodFormResult({
    required this.name,
    required this.category,
    required this.quantity,
  });

  final String name;
  final FoodCategory category;
  final int quantity;
}

/// Hoja inferior para agregar un alimento nuevo o editar uno existente.
class FoodFormSheet extends StatefulWidget {
  const FoodFormSheet({
    super.key,
    this.initialItem,
    this.takenNames = const <String>{},
  });

  final GroceryItem? initialItem;

  /// Nombres ya usados (en minúsculas) para validar duplicados.
  final Set<String> takenNames;

  static Future<FoodFormResult?> show(
    BuildContext context, {
    GroceryItem? initialItem,
    Set<String> takenNames = const <String>{},
  }) {
    return showModalBottomSheet<FoodFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FoodFormSheet(
        initialItem: initialItem,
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
  late int _quantity;
  String? _nameError;

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _category = initial?.category ?? FoodCategory.lacteos;
    _quantity = initial?.quantity ?? 0;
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
        quantity: _quantity,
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
                      ? 'Actualizá el nombre, la categoría o la cantidad.'
                      : 'Sumá un producto a tu checklist de la heladera.',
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
                        onSelected: (_) => setState(() => _category = category),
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
                Material(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _quantity == 0
                                  ? Icons.shopping_basket_outlined
                                  : Icons.inventory_2_outlined,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Cantidad en stock',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _quantity == 0
                                        ? 'Falta comprarlo: aparece en Faltantes'
                                        : _quantity == 1
                                            ? 'Tenés 1 unidad en la heladera'
                                            : 'Tenés $_quantity unidades en la heladera',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        QuantityStepper(
                          quantity: _quantity,
                          onDecrement: () => setState(() {
                            if (_quantity > 0) _quantity--;
                          }),
                          onIncrement: () => setState(() {
                            if (_quantity < GroceryItem.maxQuantity) {
                              _quantity++;
                            }
                          }),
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
