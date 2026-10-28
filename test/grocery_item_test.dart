import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/models/food_category.dart';
import 'package:heladera_app/models/food_emoji.dart';
import 'package:heladera_app/models/grocery_item.dart';

void main() {
  test('guarda y recupera el emoji personalizado', () {
    const item = GroceryItem(
      id: 'frutillas',
      name: 'Frutillas',
      category: FoodCategory.frutas,
      emoji: '🍓',
    );

    final restored = GroceryItem.fromJson(item.toJson());

    expect(restored.emoji, '🍓');
    expect(restored.displayEmoji, '🍓');
  });

  test('usa el emoji de la categoría si no hay uno personalizado', () {
    const item = GroceryItem(
      id: 'leche',
      name: 'Leche',
      category: FoodCategory.lacteos,
    );

    expect(item.displayEmoji, '🥛');
  });

  test('incluye emojis de limpieza y usa 🧴 como emoji de la categoría', () {
    const item = GroceryItem(
      id: 'lavandina',
      name: 'Lavandina',
      category: FoodCategory.limpieza,
    );

    expect(item.displayEmoji, '🧴');
    expect(
      FoodEmoji.choices,
      containsAll(<String>['🧴', '🧼', '🧽', '🪣', '🧹', '🫧']),
    );
  });
}
