import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a trip cover or profile image and emits progress 0.0 -> 1.0
  Stream<double> uploadTripCover({
    required String tripId,
    required File file,
    required void Function(String downloadUrl) onComplete,
  }) async* {
    final ref = _storage.ref().child('trip_covers/$tripId/cover.jpg');
    final uploadTask = ref.putFile(
      file,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    await for (final snapshot in uploadTask.snapshotEvents) {
      final total = snapshot.totalBytes;
      if (total > 0) {
        yield snapshot.bytesTransferred / total;
      }
      if (snapshot.state == TaskState.success) {
        final url = await ref.getDownloadURL();
        onComplete(url);
      }
    }
  }
}
