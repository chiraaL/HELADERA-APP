import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/controllers/grocery_controller.dart';
import 'package:heladera_app/models/activity_event.dart';
import 'package:heladera_app/models/family_profile.dart';
import 'package:heladera_app/models/food_category.dart';
import 'package:heladera_app/models/grocery_item.dart';
import 'package:heladera_app/models/item_filter.dart';
import 'package:heladera_app/repositories/in_memory_grocery_repository.dart';
import 'package:heladera_app/services/notification_dispatcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _flushStreams() => pumpEventQueue();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  GroceryController createController(
    InMemoryGroceryRepository repository, {
    FamilyProfile actor = FamilyProfile.lorena,
    NotificationDispatcher? notifications,
  }) {
    return GroceryController(
      repository: repository,
      actor: actor,
      deviceId: 'device-test',
      notifications: notifications,
    );
  }

  test('carga vacío y agrega alimentos al repositorio compartido', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });

    await controller.load();
    expect(controller.isLoading, isFalse);
    expect(controller.items, isEmpty);

    final added = await controller.addItem(
      name: '  Leche  ',
      category: FoodCategory.refrigerados,
      emoji: '🥛',
    );
    expect(added, isNotNull);
    expect(added!.name, 'Leche');
    expect(added.emoji, '🥛');
    await _flushStreams();

    expect(controller.missingCount, 1);
    expect(controller.inStockCount, 0);
    expect(repository.items, hasLength(1));
    expect(repository.items.first.name, 'Leche');
    expect(repository.items.first.category, FoodCategory.refrigerados);
    expect(repository.items.first.quantity, 0);

    final activity = await controller.activityStream.first;
    expect(activity, hasLength(1));
    expect(activity.first.type, ActivityType.added);
    expect(activity.first.actorName, 'Lorena');
  });

  test('evita nombres duplicados sin distinguir mayúsculas', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    await controller.addItem(
        name: 'Leche', category: FoodCategory.refrigerados);
    await _flushStreams();
    final duplicate = await controller.addItem(
      name: 'LECHE',
      category: FoodCategory.bebidas,
    );
    await _flushStreams();

    expect(duplicate, isNull);
    expect(controller.totalCount, 1);
    expect(controller.isNameTaken('leche'), isTrue);
  });

  test('ajusta la cantidad y deriva el estado', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    final item = await controller.addItem(
      name: 'Queso',
      category: FoodCategory.refrigerados,
      quantity: 2,
    );
    await _flushStreams();
    expect(item!.quantity, 2);
    expect(controller.missingCount, 0);
    expect(controller.inStockCount, 1);

    await controller.changeQuantity(item.id, -2);
    await _flushStreams();
    expect(controller.missingCount, 1);
    expect(controller.inStockCount, 0);

    await controller.changeQuantity(item.id, -5);
    await _flushStreams();
    expect(controller.items.first.quantity, 0);

    await controller.changeQuantity(item.id, 5000);
    await _flushStreams();
    expect(controller.items.first.quantity, GroceryItem.maxQuantity);

    final activity = await controller.activityStream.first;
    expect(
      activity.any((event) => event.type == ActivityType.outOfStock),
      isTrue,
    );
  });

  test('actualiza la cantidad en pantalla antes de que el repositorio confirme',
      () async {
    final repository = _DelayedGroceryRepository(
      initialItems: const <GroceryItem>[
        GroceryItem(
          id: 'queso',
          name: 'Queso',
          category: FoodCategory.refrigerados,
          quantity: 1,
        ),
      ],
    );
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();
    expect(controller.items.first.quantity, 1);

    final pending = controller.changeQuantity('queso', 1);
    expect(controller.items.first.quantity, 2);

    repository.release();
    expect(await pending, 2);
    await _flushStreams();
    expect(controller.items.first.quantity, 2);
  });

  test('elimina y restaura un alimento', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    final item = await controller.addItem(
      name: 'Tomate',
      category: FoodCategory.verduras,
    );
    await _flushStreams();
    final removed = await controller.removeItem(item!.id);
    await _flushStreams();
    expect(removed?.name, 'Tomate');
    expect(controller.items, isEmpty);

    await controller.restoreItem(removed!);
    await _flushStreams();
    expect(controller.items, hasLength(1));
    expect(controller.items.first.name, 'Tomate');
  });

  test('ordena faltantes primero y filtra/busca', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    await controller.addItem(
      name: 'Leche',
      category: FoodCategory.refrigerados,
      quantity: 1,
    );
    await controller.addItem(
      name: 'Queso',
      category: FoodCategory.refrigerados,
    );
    await controller.addItem(
      name: 'Tomate',
      category: FoodCategory.verduras,
    );
    await _flushStreams();

    expect(
      controller.visibleItems.map((item) => item.name).toList(),
      <String>['Queso', 'Leche', 'Tomate'],
    );

    await controller.setFilter(ItemFilter.missing);
    expect(
      controller.visibleItems.map((item) => item.name).toList(),
      <String>['Queso', 'Tomate'],
    );

    controller.setQuery('tom');
    expect(
      controller.visibleItems.map((item) => item.name).toList(),
      <String>['Tomate'],
    );
  });

  test('filtra por categoría en todas las pestañas y persiste la selección',
      () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    await controller.addItem(
      name: 'Leche',
      category: FoodCategory.refrigerados,
      quantity: 1,
    );
    await controller.addItem(
      name: 'Detergente',
      category: FoodCategory.limpieza,
    );
    await controller.addItem(
      name: 'Carne',
      category: FoodCategory.carnes,
      quantity: 1,
    );
    await _flushStreams();

    await controller.setCategoryFilter(<FoodCategory>{FoodCategory.limpieza});
    expect(controller.hasCategoryFilter, isTrue);
    expect(controller.countFor(ItemFilter.all), 1);
    expect(controller.countFor(ItemFilter.missing), 1);
    expect(controller.countFor(ItemFilter.inStock), 0);
    expect(
      controller.visibleItems.map((item) => item.name).toList(),
      <String>['Detergente'],
    );

    await controller.setFilter(ItemFilter.inStock);
    expect(controller.visibleItems, isEmpty);

    await controller.setFilter(ItemFilter.missing);
    expect(
      controller.visibleItems.map((item) => item.name).toList(),
      <String>['Detergente'],
    );

    final secondController = createController(repository);
    addTearDown(secondController.dispose);
    await secondController.load();
    expect(
      secondController.categoryFilter,
      <FoodCategory>{FoodCategory.limpieza},
    );

    await controller.clearCategoryFilter();
    expect(controller.hasCategoryFilter, isFalse);
    expect(controller.countFor(ItemFilter.all), 3);
  });

  test('avisa solo cuando un producto se termina', () async {
    final repository = InMemoryGroceryRepository();
    final notifications = _FakeNotificationDispatcher();
    final controller = createController(
      repository,
      notifications: notifications,
    );
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    final added = await controller.addItem(
      name: 'Leche',
      category: FoodCategory.refrigerados,
      quantity: 1,
    );
    await _flushStreams();
    expect(added, isNotNull);

    await controller.changeQuantity(added!.id, -1);
    await _flushStreams();
    expect(notifications.outOfStockCalls, 1);
    expect(notifications.lastItemId, added.id);
    expect(notifications.lastItemName, 'Leche');

    // La compra repone el stock, pero no envía ninguna notificación.
    await controller.purchaseItems(<String, int>{added.id: 2});
    await _flushStreams();
    expect(notifications.outOfStockCalls, 1);

    await controller.changeQuantity(added.id, 1);
    await _flushStreams();
    expect(notifications.outOfStockCalls, 1);

    final updated = await controller.updateItem(
      added.id,
      name: 'Leche',
      category: FoodCategory.refrigerados,
      quantity: 0,
    );
    await _flushStreams();
    expect(updated, isTrue);
    expect(notifications.outOfStockCalls, 2);
  });

  test('persiste el filtro seleccionado en este celular', () async {
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    await controller.setFilter(ItemFilter.inStock);

    final secondController = createController(repository);
    addTearDown(secondController.dispose);
    await secondController.load();
    expect(secondController.filter, ItemFilter.inStock);
  });

  test('migra el filtro viejo de lácteos a refrigerados', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'heladera.category_filter.v1': 'lacteos',
    });
    final repository = InMemoryGroceryRepository();
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    expect(
      controller.categoryFilter,
      <FoodCategory>{FoodCategory.refrigerados},
    );
  });

  test('compra solo lo tildado, con la cantidad indicada y sin pisar stock',
      () async {
    final repository = InMemoryGroceryRepository(
      initialItems: const <GroceryItem>[
        GroceryItem(
          id: 'leche',
          name: 'Leche',
          category: FoodCategory.refrigerados,
        ),
        GroceryItem(
          id: 'queso',
          name: 'Queso',
          category: FoodCategory.refrigerados,
        ),
        GroceryItem(
          id: 'yogur',
          name: 'Yogur',
          category: FoodCategory.refrigerados,
          quantity: 2,
        ),
      ],
    );
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    final result = await controller.purchaseItems(<String, int>{
      'leche': 2,
      'queso': 1,
      'yogur': 5,
    });
    await _flushStreams();

    expect(result.products, 2);
    expect(result.units, 3);
    expect(result.skipped, 1);
    expect(
      repository.items.singleWhere((item) => item.id == 'leche').quantity,
      2,
    );
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').quantity,
      1,
    );
    expect(
      repository.items.singleWhere((item) => item.id == 'yogur').quantity,
      2,
    );

    final activity = await controller.activityStream.first;
    expect(activity.first.type, ActivityType.purchase);
    expect(activity.first.actorName, 'Lorena');
    expect(activity.first.unitCount, 3);
    expect(activity.first.message, contains('Lorena compró 2 Leche, 1 Queso'));
  });

  test('si otro celular ya repuso, la compra se omite', () async {
    final repository = InMemoryGroceryRepository(
      initialItems: const <GroceryItem>[
        GroceryItem(
          id: 'leche',
          name: 'Leche',
          category: FoodCategory.refrigerados,
        ),
      ],
    );
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();

    await repository.adjustQuantity(
      'leche',
      3,
      actor: FamilyProfile.horacio,
      deviceId: 'device-horacio',
    );
    await _flushStreams();
    expect(controller.items.first.quantity, 3);

    final result = await controller.purchaseItems(<String, int>{'leche': 2});
    expect(result.products, 0);
    expect(result.skipped, 1);
    expect(repository.items.first.quantity, 3);
  });

  test('recibe cambios de otro dispositivo en tiempo real', () async {
    final repository = InMemoryGroceryRepository(
      initialItems: const <GroceryItem>[
        GroceryItem(
          id: 'leche',
          name: 'Leche',
          category: FoodCategory.refrigerados,
        ),
      ],
    );
    final controller = createController(repository);
    addTearDown(() async {
      controller.dispose();
      await repository.dispose();
    });
    await controller.load();
    expect(controller.items.first.quantity, 0);

    await repository.adjustQuantity(
      'leche',
      2,
      actor: FamilyProfile.horacio,
      deviceId: 'device-horacio',
    );
    await _flushStreams();

    expect(controller.items.first.quantity, 2);
    expect(controller.missingCount, 0);
  });
}

class _DelayedGroceryRepository extends InMemoryGroceryRepository {
  _DelayedGroceryRepository({super.initialItems});

  final Completer<void> _gate = Completer<void>();

  void release() => _gate.complete();

  @override
  Future<int> adjustQuantity(
    String id,
    int delta, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    await _gate.future;
    return super.adjustQuantity(
      id,
      delta,
      actor: actor,
      deviceId: deviceId,
    );
  }
}

class _FakeNotificationDispatcher implements NotificationDispatcher {
  int outOfStockCalls = 0;
  String? lastItemId;
  String? lastItemName;

  @override
  Future<void> notifyOutOfStock({
    required String itemId,
    required String itemName,
  }) async {
    outOfStockCalls++;
    lastItemId = itemId;
    lastItemName = itemName;
  }
}
