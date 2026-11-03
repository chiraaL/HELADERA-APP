import 'package:flutter/foundation.dart';

import 'food_category.dart';

/// Un alimento de la heladera.
///
/// [inStock] indica si hay o no hay. Los datos viejos que guardaban una
/// cantidad se migran automáticamente: cualquier cantidad mayor a 0 se
/// considera que hay.
@immutable
class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    required this.category,
    this.inStock = false,
    this.emoji = '',
  });

  /// Reconstruye un item desde `shared_preferences` o Firestore.
  ///
  /// Es tolerante a datos viejos: si existe `quantity`, se usa para decidir
  /// si hay stock. Si no existe, se lee el booleano `inStock`.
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
      inStock: _readInStock(json),
      emoji: json['emoji'] is String ? (json['emoji'] as String).trim() : '',
    );
  }

  final String id;
  final String name;
  final FoodCategory category;
  final bool inStock;

  /// Emoji elegido para mostrar en la tarjeta. Si está vacío se usa el emoji
  /// de la categoría.
  final String emoji;

  String get displayEmoji {
    final cleanEmoji = emoji.trim();
    return cleanEmoji.isEmpty ? category.emoji : cleanEmoji;
  }

  GroceryItem copyWith({
    String? name,
    FoodCategory? category,
    bool? inStock,
    String? emoji,
  }) {
    return GroceryItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      inStock: inStock ?? this.inStock,
      emoji: emoji ?? this.emoji,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category.name,
      'inStock': inStock,
      // Se mantiene `quantity` para que las versiones anteriores de la app
      // sigan leyendo 1 (hay) o 0 (no hay) sin romperse.
      'quantity': inStock ? 1 : 0,
      'emoji': emoji,
    };
  }

  static bool _readInStock(Map<String, dynamic> json) {
    final rawQuantity = json['quantity'];
    if (rawQuantity is num) return rawQuantity > 0;
    return json['inStock'] == true;
  }
}
