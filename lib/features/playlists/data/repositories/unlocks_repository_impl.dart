import '../../domain/repositories/unlocks_repository.dart';
import '../models/unlock_record_model.dart';
import '../models/payment_method.dart';
import '../datasources/unlocks_remote_datasource.dart';

class UnlocksRepositoryImpl implements UnlocksRepository {
  final UnlocksRemoteDataSource remoteDataSource;

  UnlocksRepositoryImpl({required this.remoteDataSource});

  @override
  Future<UnlockRecordModel> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    try {
      return await remoteDataSource.createUnlock(
        teacherId: teacherId,
        playlistId: playlistId,
        studentId: studentId,
        paymentMethod: paymentMethod,
        notes: notes,
      );
    } catch (e) {
      throw Exception('فشل في فتح البلاي ليست: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteUnlock(String unlockId) async {
    try {
      await remoteDataSource.deleteUnlock(unlockId);
    } catch (e) {
      throw Exception('فشل في إلغاء الوصول: ${e.toString()}');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getPlaylistUnlocks(String playlistId) async {
    try {
      return await remoteDataSource.getPlaylistUnlocks(playlistId);
    } catch (e) {
      throw Exception('فشل في تحميل سجلات الفتح: ${e.toString()}');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getStudentUnlocks(String studentId) async {
    try {
      return await remoteDataSource.getStudentUnlocks(studentId);
    } catch (e) {
      throw Exception('فشل في تحميل البلاي ليستات المفتوحة: ${e.toString()}');
    }
  }
}
