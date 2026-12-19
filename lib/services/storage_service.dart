import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food_category.dart';
import '../models/grocery_item.dart';
import '../models/item_filter.dart';

/// Persistencia local con `shared_preferences`.
///
/// Los alimentos se guardan como una lista JSON en una única clave para que
/// la lectura/escritura sea atómica y rápida.
class StorageService {
  static const String _itemsKey = 'heladera.items.v1';
  static const String _filterKey = 'heladera.filter.v1';
  static const String _categoryFilterKey = 'heladera.category_filter.v1';
  static const String _popMutedKey = 'heladera.pop_muted.v1';
  static const String _householdIdKey = 'heladera.household_id.v1';

  Future<List<GroceryItem>> loadItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_itemsKey);
      if (raw == null || raw.trim().isEmpty) return <GroceryItem>[];

      final decoded = jsonDecode(raw);
      if (decoded is! List) return <GroceryItem>[];

      final items = <GroceryItem>[];
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final item = GroceryItem.fromJson(Map<String, dynamic>.from(entry));
        if (item.name.isNotEmpty) items.add(item);
      }
      return items;
    } catch (error) {
      debugPrint('No se pudo leer la lista guardada: $error');
      return <GroceryItem>[];
    }
  }

  Future<void> saveItems(List<GroceryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      items.map((item) => item.toJson()).toList(growable: false),
    );
    await prefs.setString(_itemsKey, encoded);
  }

  Future<ItemFilter> loadFilter() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ItemFilter.fromName(prefs.getString(_filterKey));
    } catch (error) {
      debugPrint('No se pudo leer el filtro guardado: $error');
      return ItemFilter.all;
    }
  }

  Future<void> saveFilter(ItemFilter filter) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_filterKey, filter.name);
  }

  Future<Set<FoodCategory>> loadCategoryFilter() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_categoryFilterKey);
      if (raw == null || raw.trim().isEmpty) return <FoodCategory>{};

      final categories = <FoodCategory>{};
      for (final name in raw.split(',')) {
        final category = FoodCategory.tryParse(name.trim());
        if (category != null) categories.add(category);
      }
      return categories;
    } catch (error) {
      debugPrint('No se pudo leer el filtro de categorías: $error');
      return <FoodCategory>{};
    }
  }

  Future<void> saveCategoryFilter(Set<FoodCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _categoryFilterKey,
      categories.map((category) => category.name).join(','),
    );
  }

  Future<bool> loadPopMuted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_popMutedKey) ?? false;
    } catch (error) {
      debugPrint('No se pudo leer la preferencia de sonido: $error');
      return false;
    }
  }

  Future<void> savePopMuted(bool muted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_popMutedKey, muted);
  }

  Future<String?> loadHouseholdId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_householdIdKey);
    } catch (error) {
      debugPrint('No se pudo leer el código de familia: $error');
      return null;
    }
  }

  Future<void> saveHouseholdId(String householdId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_householdIdKey, householdId);
  }

  Future<void> clearHouseholdId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_householdIdKey);
  }
}
