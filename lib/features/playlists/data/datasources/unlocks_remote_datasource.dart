import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/unlock_record_model.dart';
import '../models/payment_method.dart';

abstract class UnlocksRemoteDataSource {
  /// Create a new unlock record for a student
  /// Stores in the root-level playlist_unlocks collection
  Future<UnlockRecordModel> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  });

  /// Delete an unlock record (revoke access)
  Future<void> deleteUnlock(String unlockId);

  /// Get all unlock records for a specific playlist
  Future<List<UnlockRecordModel>> getPlaylistUnlocks(String playlistId);

  /// Get all unlock records for a specific student
  Future<List<UnlockRecordModel>> getStudentUnlocks(String studentId);
}

class UnlocksRemoteDataSourceImpl implements UnlocksRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  UnlocksRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<UnlockRecordModel> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    try {
      final unlockId = uuid.v4();
      final now = DateTime.now();

      final unlock = UnlockRecordModel(
        id: unlockId,
        teacherId: teacherId,
        playlistId: playlistId,
        studentId: studentId,
        unlockedAt: now,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      await firestore
          .collection('playlist_unlocks')
          .doc(unlockId)
          .set(unlock.toFirestore());

      return unlock;
    } catch (e) {
      throw Exception('Failed to create unlock: $e');
    }
  }

  @override
  Future<void> deleteUnlock(String unlockId) async {
    try {
      await firestore.collection('playlist_unlocks').doc(unlockId).delete();
    } catch (e) {
      throw Exception('Failed to delete unlock: $e');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getPlaylistUnlocks(String playlistId) async {
    try {
      final snapshot = await firestore
          .collection('playlist_unlocks')
          .where('playlistId', isEqualTo: playlistId)
          .orderBy('unlockedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => UnlockRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load playlist unlocks: $e');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getStudentUnlocks(String studentId) async {
    try {
      final snapshot = await firestore
          .collection('playlist_unlocks')
          .where('studentId', isEqualTo: studentId)
          .orderBy('unlockedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => UnlockRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load student unlocks: $e');
    }
  }
}
