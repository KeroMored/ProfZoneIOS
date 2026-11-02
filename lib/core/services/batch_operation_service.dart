import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for performing batch operations efficiently
/// Reduces network round trips and improves performance
class BatchOperationService {
  final FirebaseFirestore firestore;

  BatchOperationService({required this.firestore});

  /// Maximum operations per batch (Firestore limit is 500)
  static const int maxBatchSize = 500;

  // ==================== BATCH WRITES ====================

  /// Execute multiple writes in batches of 500
  Future<void> executeBatchWrites(
    List<void Function(WriteBatch batch)> operations,
  ) async {
    if (operations.isEmpty) return;

    // Split into chunks of 500
    for (int i = 0; i < operations.length; i += maxBatchSize) {
      final chunk = operations.sublist(
        i,
        i + maxBatchSize > operations.length ? operations.length : i + maxBatchSize,
      );

      final batch = firestore.batch();
      for (final operation in chunk) {
        operation(batch);
      }
      await batch.commit();
    }
  }

  // ==================== BULK ATTENDANCE ====================

  /// Mark attendance for multiple students at once
  Future<void> bulkMarkAttendance({
    required String sessionId,
    required String teacherId,
    required String groupId,
    required List<Map<String, dynamic>> records,
  }) async {
    final batch = firestore.batch();

    int presentCount = 0;
    int absentCount = 0;
    int lateCount = 0;
    int excusedCount = 0;

    for (final recordData in records) {
      final recordRef = firestore.collection('attendance_records').doc(recordData['id']);
      batch.set(recordRef, recordData);

      final status = recordData['status'] as String;
      switch (status.toLowerCase()) {
        case 'present':
          presentCount++;
          break;
        case 'absent':
          absentCount++;
          break;
        case 'late':
          lateCount++;
          break;
        case 'excused':
          excusedCount++;
          break;
      }
    }

    // Update session counters atomically
    final sessionRef = firestore.collection('attendance_sessions').doc(sessionId);
    batch.update(sessionRef, {
      'totalStudents': records.length,
      'presentCount': presentCount,
      'absentCount': absentCount,
      'lateCount': lateCount,
      'excusedCount': excusedCount,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ==================== BULK PAYMENTS ====================

  /// Create multiple payments at once
  Future<void> bulkCreatePayments(
    List<Map<String, dynamic>> payments,
  ) async {
    if (payments.isEmpty) return;

    for (int i = 0; i < payments.length; i += maxBatchSize) {
      final chunk = payments.sublist(
        i,
        i + maxBatchSize > payments.length ? payments.length : i + maxBatchSize,
      );

      final batch = firestore.batch();

      for (final paymentData in chunk) {
        final paymentRef = firestore.collection('payments').doc(paymentData['id']);
        batch.set(paymentRef, paymentData);
      }

      await batch.commit();
    }
  }

  // ==================== DELETE WITH CASCADE ====================

  /// Delete session and all related records atomically
  Future<void> deleteSessionWithRecords(String sessionId) async {
    // Get all records for this session
    final recordsSnapshot = await firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .get();

    // Split deletion into batches
    for (int i = 0; i < recordsSnapshot.docs.length; i += maxBatchSize) {
      final chunk = recordsSnapshot.docs.sublist(
        i,
        i + maxBatchSize > recordsSnapshot.docs.length
            ? recordsSnapshot.docs.length
            : i + maxBatchSize,
      );

      final batch = firestore.batch();

      for (final doc in chunk) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    }

    // Delete session itself
    await firestore.collection('attendance_sessions').doc(sessionId).delete();
  }

  // ==================== BULK NOTIFICATIONS ====================

  /// Send notifications to multiple students
  Future<void> bulkCreateNotifications({
    required List<String> recipientIds,
    required Map<String, dynamic> notificationTemplate,
    required String Function(String recipientId) idGenerator,
  }) async {
    if (recipientIds.isEmpty) return;

    for (int i = 0; i < recipientIds.length; i += maxBatchSize) {
      final chunk = recipientIds.sublist(
        i,
        i + maxBatchSize > recipientIds.length ? recipientIds.length : i + maxBatchSize,
      );

      final batch = firestore.batch();

      for (final recipientId in chunk) {
        final notificationId = idGenerator(recipientId);
        final notificationRef = firestore.collection('notifications').doc(notificationId);

        batch.set(notificationRef, {
          ...notificationTemplate,
          'recipientId': recipientId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    }
  }

  // ==================== TRANSACTIONAL OPERATIONS ====================

  /// Mark attendance with automatic counter updates (transactional)
  Future<void> markAttendanceTransactional({
    required String recordId,
    required Map<String, dynamic> recordData,
    required String sessionId,
    required String teacherId,
    required String studentId,
    required String status,
  }) async {
    await firestore.runTransaction((transaction) async {
      // Create attendance record
      final recordRef = firestore.collection('attendance_records').doc(recordId);
      transaction.set(recordRef, recordData);

      // Update session counters
      final sessionRef = firestore.collection('attendance_sessions').doc(sessionId);
      final sessionCounterUpdates = <String, dynamic>{
        'totalStudents': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      switch (status.toLowerCase()) {
        case 'present':
          sessionCounterUpdates['presentCount'] = FieldValue.increment(1);
          break;
        case 'absent':
          sessionCounterUpdates['absentCount'] = FieldValue.increment(1);
          break;
        case 'late':
          sessionCounterUpdates['lateCount'] = FieldValue.increment(1);
          break;
        case 'excused':
          sessionCounterUpdates['excusedCount'] = FieldValue.increment(1);
          break;
      }

      transaction.update(sessionRef, sessionCounterUpdates);

      // Update student stats
      final studentStatsRef = firestore.collection('student_stats').doc('${teacherId}_$studentId');
      final studentCounterUpdates = <String, dynamic>{
        'totalSessions': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      switch (status.toLowerCase()) {
        case 'present':
          studentCounterUpdates['presentCount'] = FieldValue.increment(1);
          break;
        case 'absent':
          studentCounterUpdates['absentCount'] = FieldValue.increment(1);
          break;
        case 'late':
          studentCounterUpdates['lateCount'] = FieldValue.increment(1);
          break;
        case 'excused':
          studentCounterUpdates['excusedCount'] = FieldValue.increment(1);
          break;
      }

      transaction.set(studentStatsRef, studentCounterUpdates, SetOptions(merge: true));
    });
  }

  // ==================== BULK UPDATES ====================

  /// Update multiple documents at once
  Future<void> bulkUpdate({
    required String collection,
    required List<String> documentIds,
    required Map<String, dynamic> updates,
  }) async {
    if (documentIds.isEmpty) return;

    for (int i = 0; i < documentIds.length; i += maxBatchSize) {
      final chunk = documentIds.sublist(
        i,
        i + maxBatchSize > documentIds.length ? documentIds.length : i + maxBatchSize,
      );

      final batch = firestore.batch();

      for (final docId in chunk) {
        final docRef = firestore.collection(collection).doc(docId);
        batch.update(docRef, {
          ...updates,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    }
  }
}
