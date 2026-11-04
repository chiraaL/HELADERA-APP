import '../models/activity_event.dart';
import '../models/family_profile.dart';
import '../models/grocery_item.dart';

/// Resultado de confirmar una compra.
class PurchaseResult {
  const PurchaseResult({
    required this.products,
    required this.skipped,
  });

  final int products;
  final int skipped;

  bool get hasPurchases => products > 0;
}

/// Fuente de datos compartida por los dispositivos.
abstract class GroceryRepository {
  /// Emite la lista completa cada vez que cambia en cualquier dispositivo.
  Stream<List<GroceryItem>> watchItems();

  /// Emite los sucesos de los últimos 7 días, del más nuevo al más viejo.
  Stream<List<ActivityEvent>> watchActivity({int limit = 200});

  Future<void> addItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  });

  Future<void> updateItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  });

  /// Marca un alimento como disponible o faltante.
  Future<void> setInStock(
    String id,
    bool inStock, {
    required FamilyProfile actor,
    required String deviceId,
  });

  /// Marca como disponibles los productos indicados.
  ///
  /// Solo actualiza los que siguen faltando; los que otro usuario ya repuso se
  /// informan en [PurchaseResult.skipped].
  Future<PurchaseResult> purchaseItems({
    required Set<String> itemIds,
    required FamilyProfile actor,
    required String deviceId,
  });

  Future<void> deleteItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  });

  Future<void> restoreItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  });
}
