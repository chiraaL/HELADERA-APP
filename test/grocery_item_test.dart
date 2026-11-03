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
      category: FoodCategory.refrigerados,
    );

    expect(item.displayEmoji, '🥛');
  });

  test('migra cantidades viejas a hay o no hay', () {
    final withStock = GroceryItem.fromJson(<String, dynamic>{
      'id': 'leche',
      'name': 'Leche',
      'category': 'refrigerados',
      'quantity': 3,
    });
    final empty = GroceryItem.fromJson(<String, dynamic>{
      'id': 'queso',
      'name': 'Queso',
      'category': 'refrigerados',
      'quantity': 0,
    });
    final legacyBoolean = GroceryItem.fromJson(<String, dynamic>{
      'id': 'yogur',
      'name': 'Yogur',
      'category': 'refrigerados',
      'inStock': true,
    });

    expect(withStock.inStock, isTrue);
    expect(empty.inStock, isFalse);
    expect(legacyBoolean.inStock, isTrue);
  });

  test('escribe inStock y quantity para compatibilidad', () {
    const item = GroceryItem(
      id: 'leche',
      name: 'Leche',
      category: FoodCategory.refrigerados,
      inStock: true,
    );

    final json = item.toJson();

    expect(json['inStock'], isTrue);
    expect(json['quantity'], 1);
    expect(GroceryItem.fromJson(json).inStock, isTrue);
  });

  test('incluye refrigerados, congelados y harinados sin lácteos', () {
    final names = FoodCategory.values.map((category) => category.name).toSet();

    expect(
      names,
      containsAll(<String>['refrigerados', 'congelados', 'harinados']),
    );
    expect(names, isNot(contains('lacteos')));
    expect(FoodCategory.congelados.label, 'Congelados');
    expect(FoodCategory.harinados.label, 'Harinados');
  });

  test('migra la categoría vieja lácteos a refrigerados', () {
    expect(FoodCategory.tryParse('lacteos'), FoodCategory.refrigerados);
    expect(FoodCategory.fromName('lacteos'), FoodCategory.refrigerados);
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

  test('incluye los emojis de los productos pedidos', () {
    expect(
      FoodEmoji.choices,
      containsAll(<String>[
        '🫙',
        '🌭',
        '🥧',
        '🧅',
        '🥔',
        '🫒',
        '🥣',
        '🍲',
        '🧂',
        '🪨',
        '🧺',
        '🧴',
        '🧻',
      ]),
    );
    expect(FoodEmoji.labelFor('🫙'), 'Mayonesa');
    expect(FoodEmoji.labelFor('🌭'), 'Salchichas');
    expect(FoodEmoji.labelFor('🥧'), 'Tarta');
    expect(FoodEmoji.labelFor('🧅'), 'Cebolla');
    expect(FoodEmoji.labelFor('🥔'), 'Papa');
    expect(FoodEmoji.labelFor('🫒'), 'Aceite');
    expect(FoodEmoji.labelFor('🥣'), 'Caldo');
    expect(FoodEmoji.labelFor('🍲'), 'Sopa');
    expect(FoodEmoji.labelFor('🧂'), 'Sal fina');
    expect(FoodEmoji.labelFor('🪨'), 'Sal gruesa');
    expect(FoodEmoji.labelFor('🧺'), 'Jabón para lavarropa');
    expect(FoodEmoji.labelFor('🧴'), 'Shampoo');
    expect(FoodEmoji.labelFor('🧻'), 'Papel de cocina');
  });

  test('no repite emojis en la lista', () {
    expect(FoodEmoji.choices.toSet(), hasLength(FoodEmoji.choices.length));
  });
}
