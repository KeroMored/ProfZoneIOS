import '../../data/models/unlock_record_model.dart';
import '../../data/models/payment_method.dart';

/// Repository interface for unlock operations
/// Follows Clean Architecture by defining the contract in the domain layer
abstract class UnlocksRepository {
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
