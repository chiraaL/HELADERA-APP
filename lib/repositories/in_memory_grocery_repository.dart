import 'dart:async';

import '../models/activity_event.dart';
import '../models/family_profile.dart';
import '../models/grocery_item.dart';
import 'grocery_repository.dart';

/// Implementación en memoria usada en pruebas y como vista previa sin backend.
class InMemoryGroceryRepository implements GroceryRepository {
  InMemoryGroceryRepository({
    Iterable<GroceryItem> initialItems = const <GroceryItem>[],
    Iterable<ActivityEvent> initialActivity = const <ActivityEvent>[],
  })  : _items = List<GroceryItem>.of(initialItems),
        _activity = List<ActivityEvent>.of(initialActivity);

  final List<GroceryItem> _items;
  final List<ActivityEvent> _activity;
  final StreamController<List<GroceryItem>> _itemsController =
      StreamController<List<GroceryItem>>.broadcast();
  final StreamController<List<ActivityEvent>> _activityController =
      StreamController<List<ActivityEvent>>.broadcast();
  int _eventCounter = 0;

  List<GroceryItem> get items => List<GroceryItem>.unmodifiable(_items);

  @override
  Stream<List<GroceryItem>> watchItems() {
    return Stream<List<GroceryItem>>.multi((listener) {
      listener.add(_itemsSnapshot());
      final subscription = _itemsController.stream.listen(
        listener.add,
        onError: listener.addError,
        onDone: listener.close,
      );
      listener.onCancel = subscription.cancel;
    });
  }

  @override
  Stream<List<ActivityEvent>> watchActivity({int limit = 200}) {
    return Stream<List<ActivityEvent>>.multi((listener) {
      listener.add(_activitySnapshot(limit));
      final subscription = _activityController.stream.listen(
        (events) => listener.add(events.take(limit).toList(growable: false)),
        onError: listener.addError,
        onDone: listener.close,
      );
      listener.onCancel = subscription.cancel;
    });
  }

  @override
  Future<void> addItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    _items.removeWhere((existing) => existing.id == item.id);
    _items.add(item);
    _emitItems();
    _record(
      type: ActivityType.added,
      actor: actor,
      message: '${actor.name} agregó ${item.name}.',
    );
  }

  @override
  Future<void> updateItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final index = _items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) return;

    final previous = _items[index];
    _items[index] = item;
    _emitItems();
    if (previous.inStock && !item.inStock) {
      _record(
        type: ActivityType.outOfStock,
        actor: actor,
        message: '${actor.name} dejó sin stock ${item.name}.',
      );
    }
  }

  @override
  Future<void> setInStock(
    String id,
    bool inStock, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;

    final previous = _items[index];
    if (previous.inStock == inStock) return;

    _items[index] = previous.copyWith(inStock: inStock);
    _emitItems();
    if (previous.inStock && !inStock) {
      _record(
        type: ActivityType.outOfStock,
        actor: actor,
        message: '${actor.name} dejó sin stock ${previous.name}.',
      );
    }
  }

  @override
  Future<PurchaseResult> purchaseItems({
    required Set<String> itemIds,
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final purchased = <String>[];
    var products = 0;
    var skipped = 0;

    for (final id in itemIds) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index == -1 || _items[index].inStock) {
        skipped++;
        continue;
      }

      final item = _items[index];
      _items[index] = item.copyWith(inStock: true);
      purchased.add(item.name);
      products++;
    }

    if (purchased.isNotEmpty) {
      _emitItems();
      _record(
        type: ActivityType.purchase,
        actor: actor,
        message: '${actor.name} compró ${purchased.join(', ')}.',
        productCount: products,
      );
    }

    return PurchaseResult(products: products, skipped: skipped);
  }

  @override
  Future<void> deleteItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final before = _items.length;
    _items.removeWhere((existing) => existing.id == item.id);
    if (_items.length == before) return;
    _emitItems();
    _record(
      type: ActivityType.deleted,
      actor: actor,
      message: '${actor.name} eliminó ${item.name}.',
    );
  }

  @override
  Future<void> restoreItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    if (_items.any((existing) => existing.id == item.id)) return;
    _items.add(item);
    _emitItems();
    _record(
      type: ActivityType.restored,
      actor: actor,
      message: '${actor.name} restauró ${item.name}.',
    );
  }

  Future<void> dispose() async {
    await _itemsController.close();
    await _activityController.close();
  }

  List<GroceryItem> _itemsSnapshot() {
    return List<GroceryItem>.unmodifiable(_items);
  }

  List<ActivityEvent> _activitySnapshot(int limit) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _activity
        .where((event) => !event.createdAt.isBefore(cutoff))
        .take(limit)
        .toList(growable: false);
  }

  void _emitItems() {
    if (!_itemsController.isClosed) {
      _itemsController.add(_itemsSnapshot());
    }
  }

  void _record({
    required ActivityType type,
    required FamilyProfile actor,
    required String message,
    int productCount = 0,
  }) {
    final event = ActivityEvent(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_eventCounter++}',
      type: type,
      actorId: actor.id,
      actorName: actor.name,
      message: message,
      createdAt: DateTime.now(),
      productCount: productCount,
    );
    _activity.insert(0, event);
    if (_activity.length > 300) _activity.removeRange(300, _activity.length);
    if (!_activityController.isClosed) {
      _activityController.add(_activitySnapshot(200));
    }
  }
}
