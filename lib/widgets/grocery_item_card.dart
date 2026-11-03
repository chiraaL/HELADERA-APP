import 'package:flutter/material.dart';

import '../models/grocery_item.dart';
import '../theme/app_colors.dart';
import 'stock_toggle.dart';

/// Tarjeta de ancho completo con un alimento de la heladera.
///
/// En el modo normal, el interruptor cambia entre "No hay" y "Hay". En la
/// pestaña Faltantes se usa [purchaseMode]: la tarjeta se puede tildar para
/// marcarla como comprada.
class GroceryItemCard extends StatelessWidget {
  const GroceryItemCard({
    super.key,
    required this.item,
    required this.onStockChanged,
    required this.onDelete,
    this.confirmDelete,
    this.onTap,
    this.purchaseMode = false,
    this.selectedForPurchase = false,
    this.onPurchaseSelected,
  });

  final GroceryItem item;
  final ValueChanged<bool> onStockChanged;
  final VoidCallback onDelete;

  /// Pide confirmación antes de eliminar. Se usa tanto para el botón como para
  /// el gesto de deslizar.
  final Future<bool> Function()? confirmDelete;

  final VoidCallback? onTap;
  final bool purchaseMode;
  final bool selectedForPurchase;
  final VoidCallback? onPurchaseSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = AppColors.status(context, inStock: item.inStock);
    final selected = purchaseMode && selectedForPurchase;

    final background = purchaseMode
        ? (selected
            ? scheme.primaryContainer.withValues(alpha: 0.55)
            : AppColors.statusContainer(context, inStock: false))
        : (item.inStock
            ? scheme.surfaceContainerLow
            : AppColors.statusContainer(context, inStock: false));
    final borderColor = selected
        ? scheme.primary.withValues(alpha: 0.55)
        : item.inStock
            ? scheme.outlineVariant.withValues(alpha: 0.65)
            : statusColor.withValues(alpha: 0.30);

    return Dismissible(
      key: ValueKey<String>(item.id),
      direction: DismissDirection.endToStart,
      dismissThresholds: const <DismissDirection, double>{
        DismissDirection.endToStart: 0.35,
      },
      background: _DeleteBackground(scheme: scheme),
      confirmDismiss: (_) async {
        if (confirmDelete == null) return true;
        return confirmDelete!();
      },
      onDismissed: (_) => onDelete(),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _FoodBadge(
                      emoji: item.displayEmoji,
                      color: selected ? scheme.primary : statusColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 5),
                          _StatusPill(
                            label: selected
                                ? 'EN LA COMPRA'
                                : item.inStock
                                    ? 'HAY'
                                    : 'NO HAY',
                            color: selected ? scheme.primary : statusColor,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (purchaseMode)
                      _PurchaseCheckbox(
                        itemName: item.name,
                        selected: selectedForPurchase,
                        onTap: onPurchaseSelected,
                      )
                    else
                      _DeleteButton(
                        itemName: item.name,
                        onTap: () async {
                          if (confirmDelete == null || await confirmDelete!()) {
                            onDelete();
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (purchaseMode)
                  selectedForPurchase
                      ? _PurchaseSelectedLabel(itemName: item.name)
                      : _AddToPurchaseButton(
                          itemName: item.name,
                          onTap: onPurchaseSelected,
                        )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.inStock
                              ? 'Hay en la heladera'
                              : 'No hay: aparece en Faltantes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      StockToggle(
                        inStock: item.inStock,
                        dense: true,
                        tooltip: item.inStock
                            ? 'Marcar ${item.name} como no hay'
                            : 'Marcar ${item.name} como hay',
                        onChanged: onStockChanged,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoodBadge extends StatelessWidget {
  const _FoodBadge({required this.emoji, required this.color});

  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        emoji,
        style: const TextStyle(fontSize: 28, height: 1),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.itemName, required this.onTap});

  final String itemName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Eliminar $itemName',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: scheme.onSurfaceVariant,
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
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _AddToPurchaseButton extends StatelessWidget {
  const _AddToPurchaseButton({required this.itemName, required this.onTap});

  final String itemName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Agregar $itemName a la compra',
      child: Material(
        color: scheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 38,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_shopping_cart_rounded,
                  size: 17,
                  color: scheme.primary,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Agregar a la compra',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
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

class _PurchaseSelectedLabel extends StatelessWidget {
  const _PurchaseSelectedLabel({required this.itemName});

  final String itemName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$itemName se repone al confirmar la compra',
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 17,
            color: scheme.primary,
          ),
          const SizedBox(width: 7),
          Text(
            'Se repone al confirmar',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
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
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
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
