import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/playlists_repository.dart';
import '../models/playlist_model.dart';
import '../models/access_type.dart';
import '../datasources/playlists_remote_datasource.dart';

class PlaylistsRepositoryImpl implements PlaylistsRepository {
  final PlaylistsRemoteDataSource remoteDataSource;

  PlaylistsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      return await remoteDataSource.getTeacherPlaylists(
        teacherId: teacherId,
        limit: limit,
        lastDocument: lastDocument,
      );
    } catch (e) {
      throw Exception('فشل في تحميل البلاي ليستات: ${e.toString()}');
    }
  }

  @override
  Future<PlaylistModel> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  }) async {
    // Validation
    if (title.isEmpty || title.length > 100) {
      throw Exception('العنوان يجب أن يكون بين 1 و 100 حرف');
    }

    if (description.length > 500) {
      throw Exception('الوصف يجب ألا يزيد عن 500 حرف');
    }

    // No longer need to check for selected groups
    // Access is determined automatically based on enrollment status

    if (accessType.requiresPrice && (price == null || price <= 0)) {
      throw Exception('السعر يجب أن يكون أكبر من صفر');
    }

    try {
      return await remoteDataSource.createPlaylist(
        teacherId: teacherId,
        title: title,
        description: description,
        accessType: accessType,
        selectedGroupIds: selectedGroupIds,
        price: price,
        thumbnailUrl: thumbnailUrl,
      );
    } catch (e) {
      throw Exception('فشل في إنشاء البلاي ليست: ${e.toString()}');
    }
  }

  @override
  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  ) async {
    // Validation
    if (updates.containsKey('title')) {
      final title = updates['title'] as String;
      if (title.isEmpty || title.length > 100) {
        throw Exception('العنوان يجب أن يكون بين 1 و 100 حرف');
      }
    }

    if (updates.containsKey('description')) {
      final description = updates['description'] as String;
      if (description.length > 500) {
        throw Exception('الوصف يجب ألا يزيد عن 500 حرف');
      }
    }

    if (updates.containsKey('price')) {
      final price = updates['price'] as double?;
      if (price != null && price <= 0) {
        throw Exception('السعر يجب أن يكون أكبر من صفر');
      }
    }

    try {
      await remoteDataSource.updatePlaylist(teacherId, playlistId, updates);
    } catch (e) {
      throw Exception('فشل في تحديث البلاي ليست: ${e.toString()}');
    }
  }

  @override
  Future<void> deletePlaylist(String teacherId, String playlistId) async {
    try {
      await remoteDataSource.deletePlaylist(teacherId, playlistId);
    } catch (e) {
      throw Exception('فشل في حذف البلاي ليست: ${e.toString()}');
    }
  }

  @override
  Future<PlaylistModel> getPlaylistById(String teacherId, String playlistId) async {
    try {
      return await remoteDataSource.getPlaylistById(teacherId, playlistId);
    } catch (e) {
      throw Exception('فشل في تحميل البلاي ليست: ${e.toString()}');
    }
  }

  @override
  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      return await remoteDataSource.getAccessiblePlaylists(
        studentId: studentId,
        enrolledGroupIds: enrolledGroupIds,
      );
    } catch (e) {
      throw Exception('فشل في تحميل البلاي ليستات المتاحة: ${e.toString()}');
    }
  }

  @override
  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      return await remoteDataSource.hasAccess(
        studentId: studentId,
        playlistId: playlistId,
        enrolledGroupIds: enrolledGroupIds,
      );
    } catch (e) {
      return false;
    }
  }
}
