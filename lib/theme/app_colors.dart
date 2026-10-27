import 'package:flutter/material.dart';

/// Paleta de la aplicación.
abstract final class AppColors {
  /// Semilla azul petróleo: genera una paleta fresca azul/verde en Material 3.
  static const Color seed = Color(0xFF0E7490);

  static const Color _stockLight = Color(0xFF1B7F4B);
  static const Color _stockDark = Color(0xFF82D9A4);
  static const Color _missingLight = Color(0xFFB45309);
  static const Color _missingDark = Color(0xFFFFBE7A);

  /// Verde para "en stock" y naranja para "falta", adaptados al tema claro u
  /// oscuro.
  static Color status(BuildContext context, {required bool inStock}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (inStock) return isDark ? _stockDark : _stockLight;
    return isDark ? _missingDark : _missingLight;
  }

  /// Fondo suave para la píldora de estado.
  static Color statusContainer(
    BuildContext context, {
    required bool inStock,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return status(context, inStock: inStock)
        .withValues(alpha: isDark ? 0.18 : 0.10);
  }
}
