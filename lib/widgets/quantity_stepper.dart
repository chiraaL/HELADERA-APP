import 'package:flutter/material.dart';

import '../models/grocery_item.dart';

/// Control `−  cantidad  +` para contar unidades de un alimento.
///
/// [dense] se usa dentro de las tarjetas de la lista; el modo normal queda
/// para el formulario de alta/edición.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    this.dense = false,
    this.decrementTooltip = 'Quitar una unidad',
    this.incrementTooltip = 'Agregar una unidad',
    this.incrementEnabled = true,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final bool dense;
  final String decrementTooltip;
  final String incrementTooltip;
  final bool incrementEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final height = dense ? 38.0 : 52.0;
    final iconSize = dense ? 16.0 : 22.0;
    final numberWidth = dense ? 32.0 : 72.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: dense ? 0.72 : 0.5,
        ),
        borderRadius: BorderRadius.circular(dense ? 11 : 15),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              Expanded(
                child: _StepButton(
                  icon: Icons.remove_rounded,
                  tooltip: decrementTooltip,
                  onPressed: quantity > 0 ? onDecrement : null,
                  iconSize: iconSize,
                ),
              ),
              SizedBox(
                width: numberWidth,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$quantity',
                        style: TextStyle(
                          fontSize: dense ? 14.5 : 22,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _StepButton(
                  icon: Icons.add_rounded,
                  tooltip: incrementTooltip,
                  onPressed:
                      incrementEnabled && quantity < GroceryItem.maxQuantity
                          ? onIncrement
                          : null,
                  iconSize: iconSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.iconSize,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: enabled
                ? scheme.primary
                : scheme.onSurfaceVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
