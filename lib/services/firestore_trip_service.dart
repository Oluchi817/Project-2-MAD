import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trip_models.dart';

class FirestoreTripService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference> _itemsRef(
    String tripId,
    String dayId,
  ) {
    return _db
        .collection('trips')
        .doc(tripId)
        .collection('days')
        .doc(dayId)
        .collection('items');
  }

  Stream<List<ItineraryItem>> streamDayItems(String tripId, String dayId) {
    return _itemsRef(tripId, dayId)
        .orderBy('order')
        .snapshots()
        .map((snap) => snap.docs.map(ItineraryItem.fromDoc).toList());
  }

  Future<void> addItineraryItem({
    required String tripId,
    required String dayId,
    required ItineraryItem item,
  }) async {
    final docRef = _itemsRef(tripId, dayId).doc();
    await docRef.set(item.toMap());
  }

  /// Challenge 1: Updates ONLY the moved item's `order` field and bumps `version`
  Future<void> reorderSingleItem({
    required String tripId,
    required String dayId,
    required String itemId,
    required int newOrder,
  }) async {
    await _itemsRef(tripId, dayId).doc(itemId).update({
      'order': newOrder,
      'version': FieldValue.increment(1),
    });
  }

  Future<void> deleteItineraryItem({
    required String tripId,
    required String dayId,
    required String itemId,
  }) async {
    await _itemsRef(tripId, dayId).doc(itemId).delete();
  }
}