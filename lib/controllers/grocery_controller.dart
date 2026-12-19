import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/activity_event.dart';
import '../models/user_profile.dart';
import '../models/food_category.dart';
import '../models/grocery_item.dart';
import '../models/item_filter.dart';
import '../repositories/grocery_repository.dart';
import '../services/notification_dispatcher.dart';
import '../services/storage_service.dart';

/// Estado de la aplicación: alimentos, filtro y búsqueda.
///
/// La lista de alimentos vive en el repositorio compartido (Firestore). El
/// filtro y la búsqueda son estado local de cada celular.
class GroceryController extends ChangeNotifier {
  GroceryController({
    required GroceryRepository repository,
    required UserProfile actor,
    required String deviceId,
    StorageService? storage,
    NotificationDispatcher? notifications,
  })  : _repository = repository,
        _actor = actor,
        _deviceId = deviceId,
        _storage = storage ?? StorageService(),
        _notifications = notifications;

  final GroceryRepository _repository;
  final UserProfile _actor;
  final String _deviceId;
  final StorageService _storage;
  final NotificationDispatcher? _notifications;
  final List<GroceryItem> _items = <GroceryItem>[];
  final Random _random = Random();

  StreamSubscription<List<GroceryItem>>? _itemsSubscription;
  ItemFilter _filter = ItemFilter.all;
  Set<FoodCategory> _categoryFilter = <FoodCategory>{};
  String _query = '';
  bool _isLoading = true;
  bool _popMuted = false;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  bool get popMuted => _popMuted;
  ItemFilter get filter => _filter;
  Set<FoodCategory> get categoryFilter =>
      Set<FoodCategory>.unmodifiable(_categoryFilter);
  bool get hasCategoryFilter => _categoryFilter.isNotEmpty;
  String get query => _query;

  bool includesCategory(FoodCategory category) {
    return _categoryFilter.isEmpty || _categoryFilter.contains(category);
  }

  List<GroceryItem> get items => List<GroceryItem>.unmodifiable(_items);

  Stream<List<ActivityEvent>> get activityStream =>
      _repository.watchActivity(limit: 200);

  int get totalCount => _items.length;
  int get missingCount => _items.where((item) => !item.inStock).length;
  int get inStockCount => _items.where((item) => item.inStock).length;

  /// Items que cumplen el filtro de pestaña, categorías y búsqueda actuales.
  ///
  /// Se ordenan por categoría, luego faltantes primero y por nombre.
  List<GroceryItem> get visibleItems {
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = _items.where((item) {
      final matchesFilter = switch (_filter) {
        ItemFilter.all => true,
        ItemFilter.missing => !item.inStock,
        ItemFilter.inStock => item.inStock,
      };
      final matchesCategory = includesCategory(item.category);
      final matchesQuery = normalizedQuery.isEmpty ||
          item.name.toLowerCase().contains(normalizedQuery) ||
          item.category.label.toLowerCase().contains(normalizedQuery);
      return matchesFilter && matchesCategory && matchesQuery;
    }).toList()
      ..sort(_compareItems);
    return List<GroceryItem>.unmodifiable(filtered);
  }

  /// Cantidad de productos de cada pestaña, respetando el filtro de categorías.
  int countFor(ItemFilter filter) {
    final categoryItems =
        _items.where((item) => includesCategory(item.category));
    return switch (filter) {
      ItemFilter.all => categoryItems.length,
      ItemFilter.missing => categoryItems.where((item) => !item.inStock).length,
      ItemFilter.inStock => categoryItems.where((item) => item.inStock).length,
    };
  }

  bool isNameTaken(String name, {String? exceptId}) {
    return _hasName(name.trim(), exceptId: exceptId);
  }

  Future<void> load() async {
    try {
      _filter = await _storage.loadFilter();
      _categoryFilter = _normalizeCategoryFilter(
        await _storage.loadCategoryFilter(),
      );
      _popMuted = await _storage.loadPopMuted();
    } catch (error) {
      debugPrint('Error al cargar las preferencias: $error');
    }

    final firstSnapshot = Completer<void>();
    _itemsSubscription = _repository.watchItems().listen(
      (items) {
        if (_disposed) return;
        _items
          ..clear()
          ..addAll(items);
        _isLoading = false;
        _notify();
        if (!firstSnapshot.isCompleted) firstSnapshot.complete();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Error al escuchar los alimentos: $error');
        if (_disposed) return;
        _isLoading = false;
        _notify();
        if (!firstSnapshot.isCompleted) firstSnapshot.complete();
      },
    );

    await firstSnapshot.future;
  }

  /// Agrega un alimento. Devuelve `null` si el nombre está vacío o repetido.
  Future<GroceryItem?> addItem({
    required String name,
    required FoodCategory category,
    bool inStock = true,
    String emoji = '',
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || _hasName(cleanName)) return null;

    final item = GroceryItem(
      id: _newId(),
      name: cleanName,
      category: category,
      inStock: inStock,
      emoji: emoji.trim(),
    );
    await _repository.addItem(
      item,
      actor: _actor,
      deviceId: _deviceId,
    );
    return item;
  }

  /// Edita un alimento. Devuelve `false` si no existe o el nombre se repite.
  Future<bool> updateItem(
    String id, {
    required String name,
    required FoodCategory category,
    bool? inStock,
    String? emoji,
  }) async {
    final index = _items.indexWhere((item) => item.id == id);
    final cleanName = name.trim();
    if (index == -1 || cleanName.isEmpty || _hasName(cleanName, exceptId: id)) {
      return false;
    }

    final previous = _items[index];
    final updated = previous.copyWith(
      name: cleanName,
      category: category,
      inStock: inStock,
      emoji: emoji?.trim(),
    );
    await _repository.updateItem(
      updated,
      actor: _actor,
      deviceId: _deviceId,
    );
    if (previous.inStock && !updated.inStock) {
      unawaited(
        _notifications?.notifyOutOfStock(
          itemId: id,
          itemName: updated.name,
        ),
      );
    }
    return true;
  }

  /// Marca un alimento como disponible o faltante.
  ///
  /// El estado se actualiza en pantalla al instante y después se confirma
  /// contra Firestore. Si la red falla, se revierte el cambio.
  ///
  /// Desde la pestaña Todos no se puede pasar a "Hay": eso solo se hace
  /// confirmando la compra en Faltantes.
  Future<bool> setInStock(String id, bool inStock) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return false;

    final previous = _items[index];
    if (previous.inStock == inStock) return inStock;

    if (inStock && _filter == ItemFilter.all) {
      return previous.inStock;
    }

    _items[index] = previous.copyWith(inStock: inStock);
    _notify();

    try {
      await _repository.setInStock(
        id,
        inStock,
        actor: _actor,
        deviceId: _deviceId,
      );
      if (previous.inStock && !inStock) {
        unawaited(
          _notifications?.notifyOutOfStock(
            itemId: id,
            itemName: previous.name,
          ),
        );
      }
      return inStock;
    } catch (_) {
      // Si Firestore rechaza el cambio, deshacemos solamente este ajuste.
      final currentIndex = _items.indexWhere((item) => item.id == id);
      if (currentIndex != -1) {
        _items[currentIndex] =
            _items[currentIndex].copyWith(inStock: previous.inStock);
        _notify();
      }
      rethrow;
    }
  }

  /// Confirma la compra de los productos seleccionados.
  ///
  /// La compra no envía notificaciones: solo se avisa cuando un producto se
  /// termina.
  Future<PurchaseResult> purchaseItems(Set<String> itemIds) {
    return _repository.purchaseItems(
      itemIds: itemIds,
      actor: _actor,
      deviceId: _deviceId,
    );
  }

  Future<GroceryItem?> removeItem(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return null;

    final removed = _items[index];
    await _repository.deleteItem(
      removed,
      actor: _actor,
      deviceId: _deviceId,
    );
    return removed;
  }

  Future<void> restoreItem(GroceryItem item) {
    return _repository.restoreItem(
      item,
      actor: _actor,
      deviceId: _deviceId,
    );
  }

  Future<void> setFilter(ItemFilter filter) async {
    if (_filter == filter) return;
    _filter = filter;
    _notify();
    try {
      await _storage.saveFilter(filter);
    } catch (error) {
      debugPrint('No se pudo guardar el filtro: $error');
    }
  }

  Future<void> setCategoryFilter(Set<FoodCategory> categories) async {
    final normalized = _normalizeCategoryFilter(categories);
    if (setEquals(_categoryFilter, normalized)) return;

    _categoryFilter = normalized;
    _notify();
    try {
      await _storage.saveCategoryFilter(_categoryFilter);
    } catch (error) {
      debugPrint('No se pudo guardar el filtro de categorías: $error');
    }
  }

  Future<void> clearCategoryFilter() {
    return setCategoryFilter(<FoodCategory>{});
  }

  Future<void> setPopMuted(bool muted) async {
    if (_popMuted == muted) return;
    _popMuted = muted;
    _notify();
    try {
      await _storage.savePopMuted(muted);
    } catch (error) {
      debugPrint('No se pudo guardar la preferencia de sonido: $error');
    }
  }

  void setQuery(String query) {
    final normalized = query.trim();
    if (_query == normalized) return;
    _query = normalized;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_itemsSubscription?.cancel());
    super.dispose();
  }

  Set<FoodCategory> _normalizeCategoryFilter(
    Iterable<FoodCategory> categories,
  ) {
    final selected = Set<FoodCategory>.of(categories);
    if (selected.length == FoodCategory.values.length) {
      return <FoodCategory>{};
    }
    return selected;
  }

  bool _hasName(String name, {String? exceptId}) {
    final normalized = name.toLowerCase();
    if (normalized.isEmpty) return false;
    return _items.any(
      (item) => item.id != exceptId && item.name.toLowerCase() == normalized,
    );
  }

  String _newId() {
    return '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}';
  }

  int _compareItems(GroceryItem a, GroceryItem b) {
    final byCategory = a.category.index.compareTo(b.category.index);
    if (byCategory != 0) return byCategory;
    if (a.inStock != b.inStock) return a.inStock ? 1 : -1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
