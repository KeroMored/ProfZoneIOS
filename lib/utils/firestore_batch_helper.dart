import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreBatchHelper {
  static const int maxBatchSize = 500;

  static Future<void> batchWrite({
    required FirebaseFirestore firestore,
    required List<Map<String, dynamic>> items,
    required String collectionPath,
    String? Function(Map<String, dynamic>)? getDocId,
  }) async {
    final batches = <WriteBatch>[];
    var currentBatch = firestore.batch();
    var operationCount = 0;

    for (var item in items) {
      final docId = getDocId?.call(item);
      final docRef = docId != null
          ? firestore.collection(collectionPath).doc(docId)
          : firestore.collection(collectionPath).doc();

      currentBatch.set(docRef, item);
      operationCount++;

      if (operationCount >= maxBatchSize) {
        batches.add(currentBatch);
        currentBatch = firestore.batch();
        operationCount = 0;
      }
    }

    if (operationCount > 0) {
      batches.add(currentBatch);
    }

    for (var batch in batches) {
      await batch.commit();
    }
  }

  static Future<void> batchUpdate({
    required FirebaseFirestore firestore,
    required Map<String, Map<String, dynamic>> updates,
    required String collectionPath,
  }) async {
    final batches = <WriteBatch>[];
    var currentBatch = firestore.batch();
    var operationCount = 0;

    for (var entry in updates.entries) {
      final docRef = firestore.collection(collectionPath).doc(entry.key);
      currentBatch.update(docRef, entry.value);
      operationCount++;

      if (operationCount >= maxBatchSize) {
        batches.add(currentBatch);
        currentBatch = firestore.batch();
        operationCount = 0;
      }
    }

    if (operationCount > 0) {
      batches.add(currentBatch);
    }

    for (var batch in batches) {
      await batch.commit();
    }
  }

  static Future<void> batchDelete({
    required FirebaseFirestore firestore,
    required List<String> docIds,
    required String collectionPath,
  }) async {
    final batches = <WriteBatch>[];
    var currentBatch = firestore.batch();
    var operationCount = 0;

    for (var docId in docIds) {
      final docRef = firestore.collection(collectionPath).doc(docId);
      currentBatch.delete(docRef);
      operationCount++;

      if (operationCount >= maxBatchSize) {
        batches.add(currentBatch);
        currentBatch = firestore.batch();
        operationCount = 0;
      }
    }

    if (operationCount > 0) {
      batches.add(currentBatch);
    }

    for (var batch in batches) {
      await batch.commit();
    }
  }
}
