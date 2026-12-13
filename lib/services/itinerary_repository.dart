import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/itinerary_item.dart';

class ItineraryRepository {
  final FirebaseFirestore _db;

  ItineraryRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference _itemsRef(String tripId, String dayId) {
    return _db
        .collection('trips')
        .doc(tripId)
        .collection('days')
        .doc(dayId)
        .collection('items');
  }

  /// Challenge 3: Real-time stream of nested day items ordered by `order`
  Stream<List<ItineraryItem>> watchDayItems(String tripId, String dayId) {
    return _itemsRef(tripId, dayId)
        .orderBy('order')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => ItineraryItem.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  /// Add item to nested day subcollection
  Future<void> addItem(String tripId, String dayId, ItineraryItem item) async {
    await _itemsRef(tripId, dayId).doc(item.id).set(item.toMap());
  }

  /// Challenge 1: Update ONLY the moved item's `order` field
  Future<void> reorderSingleItem({
    required String tripId,
    required String dayId,
    required String itemId,
    required int newOrder,
    required String updatedByUid,
  }) async {
    await _itemsRef(tripId, dayId).doc(itemId).update({
      'order': newOrder,
      'version': FieldValue.increment(1),
      'updatedBy': updatedByUid,
    });
  }
}
