import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/videos_repository.dart';
import '../models/video_model.dart';
import '../datasources/videos_remote_datasource.dart';

class VideosRepositoryImpl implements VideosRepository {
  final VideosRemoteDataSource remoteDataSource;

  VideosRepositoryImpl({required this.remoteDataSource});

  @override
  Future<(List<VideoModel>, DocumentSnapshot?)> getVideos({
    required String teacherId,
    required String playlistId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      return await remoteDataSource.getVideos(
        teacherId: teacherId,
        playlistId: playlistId,
        limit: limit,
        lastDocument: lastDocument,
      );
    } catch (e) {
      throw Exception('فشل في تحميل الفيديوهات: ${e.toString()}');
    }
  }

  @override
  Future<VideoModel> createVideo({
    required String teacherId,
    required String playlistId,
    required String youtubeUrl,
    required String title,
    required String description,
    int? durationSeconds,
  }) async {
    // Validate YouTube URL
    if (!_isValidYoutubeUrl(youtubeUrl)) {
      throw Exception('رابط اليوتيوب غير صحيح');
    }

    if (title.isEmpty) {
      throw Exception('عنوان الفيديو مطلوب');
    }

    try {
      return await remoteDataSource.createVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        youtubeUrl: youtubeUrl,
        title: title,
        description: description,
        durationSeconds: durationSeconds,
      );
    } catch (e) {
      throw Exception('فشل في إضافة الفيديو: ${e.toString()}');
    }
  }

  @override
  Future<void> updateVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required Map<String, dynamic> updates,
  }) async {
    // Validate YouTube URL if present
    if (updates.containsKey('youtubeUrl')) {
      final url = updates['youtubeUrl'] as String;
      if (!_isValidYoutubeUrl(url)) {
        throw Exception('رابط اليوتيوب غير صحيح');
      }
    }

    if (updates.containsKey('title')) {
      final title = updates['title'] as String;
      if (title.isEmpty) {
        throw Exception('عنوان الفيديو مطلوب');
      }
    }

    try {
      await remoteDataSource.updateVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        videoId: videoId,
        updates: updates,
      );
    } catch (e) {
      throw Exception('فشل في تحديث الفيديو: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
  }) async {
    try {
      await remoteDataSource.deleteVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        videoId: videoId,
      );
    } catch (e) {
      throw Exception('فشل في حذف الفيديو: ${e.toString()}');
    }
  }

  @override
  Future<void> reorderVideos({
    required String teacherId,
    required String playlistId,
    required List<String> videoIds,
  }) async {
    try {
      await remoteDataSource.reorderVideos(
        teacherId: teacherId,
        playlistId: playlistId,
        videoIds: videoIds,
      );
    } catch (e) {
      throw Exception('فشل في إعادة ترتيب الفيديوهات: ${e.toString()}');
    }
  }

  @override
  String extractYoutubeVideoId(String url) {
    return remoteDataSource.extractYoutubeVideoId(url);
  }

  bool _isValidYoutubeUrl(String url) {
    try {
      final videoId = extractYoutubeVideoId(url);
      return videoId.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
