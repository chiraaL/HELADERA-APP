import 'package:flutter/material.dart';

/// Interruptor de estado: a la izquierda "No hay", a la derecha "Hay".
class StockToggle extends StatelessWidget {
  const StockToggle({
    super.key,
    required this.inStock,
    required this.onChanged,
    this.dense = false,
    this.tooltip,
  });

  final bool inStock;
  final ValueChanged<bool>? onChanged;
  final bool dense;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activeColor = inStock ? scheme.primary : scheme.onSurfaceVariant;

    final control = Semantics(
      container: true,
      label: inStock
          ? 'Hay. Tocá para marcar que no hay'
          : 'No hay. Tocá para marcar que hay',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dense ? 'No' : 'No hay',
            style: TextStyle(
              fontSize: dense ? 10.5 : 12,
              fontWeight: inStock ? FontWeight.w500 : FontWeight.w800,
              color: inStock ? scheme.onSurfaceVariant : activeColor,
            ),
          ),
          Switch.adaptive(
            value: inStock,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          Text(
            'Hay',
            style: TextStyle(
              fontSize: dense ? 10.5 : 12,
              fontWeight: inStock ? FontWeight.w800 : FontWeight.w500,
              color: inStock ? activeColor : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    if (tooltip == null) return control;
    return Tooltip(message: tooltip!, child: control);
  }
}
