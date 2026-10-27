import 'package:flutter/material.dart';

import '../models/grocery_item.dart';
import '../theme/app_colors.dart';
import 'quantity_stepper.dart';

/// Tarjeta compacta de un alimento para la cuadrícula de 3 columnas.
///
/// En el modo normal el control `− cantidad +` cambia el stock. En la pestaña
/// Faltantes se usa [purchaseMode]: la tarjeta se puede tildar y el control
/// indica cuántas unidades se van a comprar.
class GroceryItemCard extends StatelessWidget {
  const GroceryItemCard({
    super.key,
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onEdit,
    required this.onDelete,
    this.purchaseMode = false,
    this.selectedForPurchase = false,
    this.purchaseQuantity = 1,
    this.onPurchaseSelected,
    this.onPurchaseQuantityChanged,
  });

  final GroceryItem item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool purchaseMode;
  final bool selectedForPurchase;
  final int purchaseQuantity;
  final VoidCallback? onPurchaseSelected;
  final ValueChanged<int>? onPurchaseQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = AppColors.status(context, inStock: item.inStock);

    final background = purchaseMode
        ? (selectedForPurchase
            ? scheme.primaryContainer.withValues(alpha: 0.65)
            : AppColors.statusContainer(context, inStock: false))
        : (item.inStock
            ? scheme.surfaceContainerLow
            : AppColors.statusContainer(context, inStock: false));
    final borderColor = purchaseMode && selectedForPurchase
        ? scheme.primary.withValues(alpha: 0.65)
        : item.inStock
            ? scheme.outlineVariant.withValues(alpha: 0.6)
            : statusColor.withValues(alpha: 0.30);

    return Dismissible(
      key: ValueKey<String>(item.id),
      direction: DismissDirection.endToStart,
      dismissThresholds: const <DismissDirection, double>{
        DismissDirection.endToStart: 0.35,
      },
      background: _DeleteBackground(scheme: scheme),
      onDismissed: (_) => onDelete(),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            padding: const EdgeInsets.fromLTRB(8, 5, 5, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 1, top: 3),
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.15,
                            fontWeight: item.inStock
                                ? FontWeight.w600
                                : FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (purchaseMode)
                      _PurchaseCheckbox(
                        itemName: item.name,
                        selected: selectedForPurchase,
                        onTap: onPurchaseSelected,
                      )
                    else
                      Tooltip(
                        message: 'Eliminar ${item.name}',
                        child: InkWell(
                          onTap: onDelete,
                          borderRadius: BorderRadius.circular(20),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: purchaseMode && selectedForPurchase
                            ? scheme.primary
                            : statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        purchaseMode && selectedForPurchase
                            ? 'EN LA COMPRA'
                            : item.inStock
                                ? 'EN STOCK'
                                : 'FALTA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: purchaseMode && selectedForPurchase
                              ? scheme.primary
                              : statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (purchaseMode && !selectedForPurchase)
                  Tooltip(
                    message: 'Seleccionar ${item.name} para comprar',
                    child: Material(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onPurchaseSelected,
                        child: SizedBox(
                          height: 32,
                          child: Center(
                            child: Text(
                              'Comprar',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (purchaseMode)
                  QuantityStepper(
                    quantity: purchaseQuantity,
                    dense: true,
                    decrementTooltip:
                        'Comprar una unidad menos de ${item.name}',
                    incrementTooltip: 'Comprar una unidad más de ${item.name}',
                    onDecrement: purchaseQuantity <= 1
                        ? (onPurchaseSelected ?? () {})
                        : () => onPurchaseQuantityChanged
                            ?.call(purchaseQuantity - 1),
                    onIncrement: () =>
                        onPurchaseQuantityChanged?.call(purchaseQuantity + 1),
                  )
                else
                  QuantityStepper(
                    quantity: item.quantity,
                    dense: true,
                    decrementTooltip: 'Quitar una unidad de ${item.name}',
                    incrementTooltip: 'Agregar una unidad de ${item.name}',
                    onDecrement: onDecrement,
                    onIncrement: onIncrement,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PurchaseCheckbox extends StatelessWidget {
  const _PurchaseCheckbox({
    required this.itemName,
    required this.selected,
    required this.onTap,
  });

  final String itemName;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: selected
          ? 'Quitar $itemName de la compra'
          : 'Seleccionar $itemName para comprar',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 24,
          height: 24,
          child: Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 19,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(
        Icons.delete_outline_rounded,
        color: scheme.onErrorContainer,
      ),
    );
  }
}
