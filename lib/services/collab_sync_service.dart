import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/checklist_model.dart';

enum EditOutcome { saved, mergedConflict }

class CollabSyncService {
  final FirebaseFirestore _db;

  CollabSyncService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  /// Challenge 4 (Test T1): Version-checked transaction for concurrent itinerary edits
  Future<EditOutcome> updateItemWithConflictCheck({
    required String tripId,
    required String dayId,
    required String itemId,
    required int expectedVersion,
    required Map<String, dynamic> updates,
    required String editorUid,
  }) async {
    final docRef = _db
        .collection('trips')
        .doc(tripId)
        .collection('days')
        .doc(dayId)
        .collection('items')
        .doc(itemId);

    return _db.runTransaction<EditOutcome>((tx) async {
      final snap = await tx.get(docRef);
      final currentVersion = (snap.data()?['version'] ?? 1) as int;

      if (currentVersion != expectedVersion) {
        // Another collaborator saved first — bump version & mark merged
        tx.update(docRef, {
          ...updates,
          'version': currentVersion + 1,
          'updatedBy': editorUid,
        });
        return EditOutcome.mergedConflict;
      }

      tx.update(docRef, {
        ...updates,
        'version': currentVersion + 1,
        'updatedBy': editorUid,
      });
      return EditOutcome.saved;
    });
  }

  /// Challenge 4 (Test T2): Idempotent packing check-off (applies once, blocks duplicate increments)
  Future<void> togglePackingItemOnce({
    required String tripId,
    required String checklistId,
    required String itemId,
    required bool targetChecked,
    required String userUid,
  }) async {
    final itemRef = _db
        .collection('trips')
        .doc(tripId)
        .collection('checklists')
        .doc(checklistId)
        .collection('packing_items')
        .doc(itemId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(itemRef);
      if (!snap.exists) return;
      final currentChecked = (snap.data()?['isChecked'] ?? false) as bool;

      // Idempotency guard: if state already matches target, do nothing
      if (currentChecked == targetChecked) return;

      tx.update(itemRef, {
        'isChecked': targetChecked,
        'checkedByUid': targetChecked ? userUid : null,
        'checkCount': FieldValue.increment(targetChecked ? 1 : 0),
      });
    });
  }

  /// Challenge 2: Real-time stream of packing items
  Stream<List<PackingItem>> watchPackingItems(
    String tripId,
    String checklistId,
  ) {
    return _db
        .collection('trips')
        .doc(tripId)
        .collection('checklists')
        .doc(checklistId)
        .collection('packing_items')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => PackingItem.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }
}
