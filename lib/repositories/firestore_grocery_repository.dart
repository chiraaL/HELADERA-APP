import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_event.dart';
import '../models/family_profile.dart';
import '../models/grocery_item.dart';
import 'grocery_repository.dart';

/// Repositorio compartido en Firestore.
///
/// Estructura:
/// `households/{householdId}/items/{itemId}`
/// `households/{householdId}/activity/{eventId}`
/// `households/{householdId}/devices/{deviceId}`
class FirestoreGroceryRepository implements GroceryRepository {
  FirestoreGroceryRepository({
    required this.householdId,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String householdId;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _items =>
      _household.collection('items');

  CollectionReference<Map<String, dynamic>> get _activity =>
      _household.collection('activity');

  DocumentReference<Map<String, dynamic>> get _household =>
      _firestore.collection('households').doc(householdId);

  DocumentReference<Map<String, dynamic>> _item(String id) => _items.doc(id);

  @override
  Stream<List<GroceryItem>> watchItems() {
    return _items.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        return GroceryItem.fromJson(data);
      }).toList(growable: false);
    });
  }

  @override
  Stream<List<ActivityEvent>> watchActivity({int limit = 30}) {
    return _activity
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final createdAt = data['createdAt'];
        return ActivityEvent(
          id: doc.id,
          type: ActivityType.fromName(data['type'] as String?),
          actorId: data['actorId'] as String? ?? '',
          actorName: data['actorName'] as String? ?? 'Alguien',
          message: data['message'] as String? ?? '',
          createdAt:
              createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
          productCount: (data['productCount'] as num?)?.toInt() ?? 0,
          unitCount: (data['unitCount'] as num?)?.toInt() ?? 0,
        );
      }).toList(growable: false);
    });
  }

  @override
  Future<void> addItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final batch = _firestore.batch();
    batch.set(_item(item.id), _itemData(item, actor, deviceId));
    batch.set(
      _activity.doc(),
      _activityData(
        type: ActivityType.added,
        actor: actor,
        deviceId: deviceId,
        message: '${actor.name} agregó ${item.name}.',
      ),
    );
    await batch.commit();
  }

  @override
  Future<void> updateItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final itemRef = _item(item.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) return;

      final previousQuantity =
          (snapshot.data()?['quantity'] as num?)?.toInt() ?? 0;
      transaction.set(
        itemRef,
        _itemData(item, actor, deviceId),
      );
      if (previousQuantity > 0 && item.quantity == 0) {
        transaction.set(
          _activity.doc(),
          _activityData(
            type: ActivityType.outOfStock,
            actor: actor,
            deviceId: deviceId,
            message: '${actor.name} dejó sin stock ${item.name}.',
          ),
        );
      }
    });
  }

  @override
  Future<int> adjustQuantity(
    String id,
    int delta, {
    required FamilyProfile actor,
    required String deviceId,
  }) {
    final itemRef = _item(id);
    return _firestore.runTransaction<int>((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) return 0;

      final data = snapshot.data()!;
      final previousQuantity = (data['quantity'] as num?)?.toInt() ?? 0;
      final name = data['name'] as String? ?? 'Producto';
      final nextQuantity =
          (previousQuantity + delta).clamp(0, GroceryItem.maxQuantity).toInt();
      if (nextQuantity == previousQuantity) return nextQuantity;

      transaction.update(itemRef, <String, dynamic>{
        'quantity': nextQuantity,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': actor.id,
        'updatedByName': actor.name,
        'updatedByDeviceId': deviceId,
      });

      if (previousQuantity > 0 && nextQuantity == 0) {
        transaction.set(
          _activity.doc(),
          _activityData(
            type: ActivityType.outOfStock,
            actor: actor,
            deviceId: deviceId,
            message: '${actor.name} dejó sin stock $name.',
          ),
        );
      }

      return nextQuantity;
    });
  }

  @override
  Future<PurchaseResult> purchaseItems({
    required Map<String, int> quantities,
    required FamilyProfile actor,
    required String deviceId,
  }) {
    final entries = quantities.entries.toList(growable: false);
    return _firestore.runTransaction<PurchaseResult>((transaction) async {
      final snapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in entries) {
        snapshots[entry.key] = await transaction.get(_item(entry.key));
      }

      final purchased = <String>[];
      var products = 0;
      var units = 0;
      var skipped = 0;

      for (final entry in entries) {
        final snapshot = snapshots[entry.key];
        if (snapshot == null || !snapshot.exists) {
          skipped++;
          continue;
        }

        final data = snapshot.data()!;
        final currentQuantity = (data['quantity'] as num?)?.toInt() ?? 0;
        if (currentQuantity != 0) {
          skipped++;
          continue;
        }

        final quantity = entry.value.clamp(1, GroceryItem.maxQuantity).toInt();
        final name = data['name'] as String? ?? 'Producto';
        transaction.update(snapshot.reference, <String, dynamic>{
          'quantity': quantity,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': actor.id,
          'updatedByName': actor.name,
          'updatedByDeviceId': deviceId,
        });
        purchased.add('$quantity $name');
        products++;
        units += quantity;
      }

      if (purchased.isNotEmpty) {
        transaction.set(
          _activity.doc(),
          _activityData(
            type: ActivityType.purchase,
            actor: actor,
            deviceId: deviceId,
            message: '${actor.name} compró ${purchased.join(', ')}.',
            productCount: products,
            unitCount: units,
          ),
        );
      }

      return PurchaseResult(
        products: products,
        units: units,
        skipped: skipped,
      );
    });
  }

  @override
  Future<void> deleteItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final batch = _firestore.batch();
    batch.delete(_item(item.id));
    batch.set(
      _activity.doc(),
      _activityData(
        type: ActivityType.deleted,
        actor: actor,
        deviceId: deviceId,
        message: '${actor.name} eliminó ${item.name}.',
      ),
    );
    await batch.commit();
  }

  @override
  Future<void> restoreItem(
    GroceryItem item, {
    required FamilyProfile actor,
    required String deviceId,
  }) async {
    final batch = _firestore.batch();
    batch.set(_item(item.id), _itemData(item, actor, deviceId));
    batch.set(
      _activity.doc(),
      _activityData(
        type: ActivityType.restored,
        actor: actor,
        deviceId: deviceId,
        message: '${actor.name} restauró ${item.name}.',
      ),
    );
    await batch.commit();
  }

  Map<String, dynamic> _itemData(
    GroceryItem item,
    FamilyProfile actor,
    String deviceId,
  ) {
    return <String, dynamic>{
      'name': item.name,
      'category': item.category.name,
      'quantity': item.quantity,
      'emoji': item.emoji,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': actor.id,
      'updatedByName': actor.name,
      'updatedByDeviceId': deviceId,
    };
  }

  Map<String, dynamic> _activityData({
    required ActivityType type,
    required FamilyProfile actor,
    required String deviceId,
    required String message,
    int productCount = 0,
    int unitCount = 0,
  }) {
    return <String, dynamic>{
      'type': type.name,
      'actorId': actor.id,
      'actorName': actor.name,
      'actorDeviceId': deviceId,
      'message': message,
      'createdAt': FieldValue.serverTimestamp(),
      'productCount': productCount,
      'unitCount': unitCount,
    };
  }
}
