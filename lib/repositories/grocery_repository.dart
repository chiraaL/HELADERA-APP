import '../models/activity_event.dart';
import '../models/family_profile.dart';
import '../models/grocery_item.dart';

/// Resultado de confirmar una compra.
class PurchaseResult {
  const PurchaseResult({
    required this.products,
    required this.units,
    required this.skipped,
  });

  final int products;
  final int units;
  final int skipped;

  bool get hasPurchases => products > 0;
}

/// Fuente de datos compartida por los dispositivos.
abstract class GroceryRepository {
  /// Emite la lista completa cada vez que cambia en cualquier dispositivo.
  Stream<List<GroceryItem>> watchItems();

  /// Emite los últimos sucesos, del más nuevo al más viejo.
  Stream<List<ActivityEvent>> watchActivity({int limit = 30});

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

  /// Ajusta la cantidad de stock de forma atómica (delta positivo o negativo).
  Future<int> adjustQuantity(
    String id,
    int delta, {
    required FamilyProfile actor,
    required String deviceId,
  });

  /// Repone stock de los productos indicados.
  ///
  /// Solo actualiza los que siguen en 0; los que otro usuario ya repuso se
  /// informan en [PurchaseResult.skipped].
  Future<PurchaseResult> purchaseItems({
    required Map<String, int> quantities,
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
