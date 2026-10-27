import 'package:flutter/material.dart';

/// Barra inferior de la pestaña Faltantes.
///
/// Muestra cuántos productos se tildaron y confirma la compra.
class PurchaseBar extends StatelessWidget {
  const PurchaseBar({
    super.key,
    required this.productCount,
    required this.unitCount,
    required this.busy,
    required this.onPressed,
  });

  final int productCount;
  final int unitCount;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = productCount > 0 && !busy;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    productCount == 0
                        ? 'Tildá lo que compraste'
                        : '$productCount ${productCount == 1 ? 'producto' : 'productos'}'
                            ' · $unitCount ${unitCount == 1 ? 'unidad' : 'unidades'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Se repone el stock en los 3 celulares',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: enabled ? onPressed : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Comprado'),
            ),
          ],
        ),
      ),
    );
  }
}
