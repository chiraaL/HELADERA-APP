import 'package:flutter/foundation.dart';

import 'food_category.dart';

/// Un alimento de la heladera.
///
/// [quantity] indica cuántas unidades hay. Si es 0, el producto falta y se
/// incluye en la lista de compras; si es mayor a 0, está en stock.
@immutable
class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    required this.category,
    this.quantity = 0,
    this.emoji = '',
  });

  /// Límite superior para evitar cantidades absurdas.
  static const int maxQuantity = 999;

  /// Reconstruye un item desde `shared_preferences`.
  ///
  /// Es tolerante a datos viejos: si no existe `quantity`, convierte el antiguo
  /// booleano `inStock` en 1 unidad (o 0 si faltaba).
  factory GroceryItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawName = json['name'];
    final name = rawName is String ? rawName.trim() : '';
    final id = rawId is String && rawId.trim().isNotEmpty
        ? rawId.trim()
        : 'legacy_${name.toLowerCase()}';

    return GroceryItem(
      id: id,
      name: name,
      category: json['category'] is String
          ? FoodCategory.fromName(json['category'] as String)
          : FoodCategory.otros,
      quantity: _readQuantity(json),
      emoji: json['emoji'] is String ? (json['emoji'] as String).trim() : '',
    );
  }

  final String id;
  final String name;
  final FoodCategory category;
  final int quantity;

  /// Emoji elegido para mostrar en la tarjeta. Si está vacío se usa el emoji
  /// de la categoría.
  final String emoji;

  bool get inStock => quantity > 0;

  String get displayEmoji {
    final cleanEmoji = emoji.trim();
    return cleanEmoji.isEmpty ? category.emoji : cleanEmoji;
  }

  GroceryItem copyWith({
    String? name,
    FoodCategory? category,
    int? quantity,
    String? emoji,
  }) {
    return GroceryItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: (quantity ?? this.quantity).clamp(0, maxQuantity).toInt(),
      emoji: emoji ?? this.emoji,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category.name,
      'quantity': quantity,
      'emoji': emoji,
    };
  }

  static int _readQuantity(Map<String, dynamic> json) {
    final rawQuantity = json['quantity'];
    if (rawQuantity is int) {
      return rawQuantity.clamp(0, maxQuantity).toInt();
    }
    if (rawQuantity is num) {
      return rawQuantity.toInt().clamp(0, maxQuantity).toInt();
    }
    // Migración desde la versión con checkbox "En stock / Falta".
    return json['inStock'] == true ? 1 : 0;
  }
}
