import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/video_model.dart';

abstract class VideosRemoteDataSource {
  /// Get paginated videos for a playlist
  /// Returns tuple of (videos, lastDocument for pagination)
  Future<(List<VideoModel>, DocumentSnapshot?)> getVideos({
    required String teacherId,
    required String playlistId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });

  /// Create a new video in a playlist
  /// Automatically extracts videoId from youtubeUrl
  /// Uses batch to atomically increment playlist videoCount
  Future<VideoModel> createVideo({
    required String teacherId,
    required String playlistId,
    required String youtubeUrl,
    required String title,
    required String description,
    int? durationSeconds,
  });

  /// Update an existing video
  Future<void> updateVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required Map<String, dynamic> updates,
  });

  /// Delete a video
  /// Uses batch to atomically decrement playlist videoCount
  Future<void> deleteVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
  });

  /// Reorder videos by updating orderIndex for each video
  /// Uses batch updates for atomicity
  Future<void> reorderVideos({
    required String teacherId,
    required String playlistId,
    required List<String> videoIds,
  });

  /// Extract YouTube video ID from various URL formats
  String extractYoutubeVideoId(String url);
}

class VideosRemoteDataSourceImpl implements VideosRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  VideosRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<(List<VideoModel>, DocumentSnapshot?)> getVideos({
    required String teacherId,
    required String playlistId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query query = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .orderBy('orderIndex');

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      query = query.limit(limit);

      final snapshot = await query.get();
      final videos = snapshot.docs
          .map((doc) => VideoModel.fromFirestore(doc))
          .toList();
      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;

      return (videos, lastDoc);
    } catch (e) {
      throw Exception('Failed to load videos: $e');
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
    try {
      final videoId = uuid.v4();
      final now = DateTime.now();
      final extractedVideoId = extractYoutubeVideoId(youtubeUrl);

      // Get current video count to set order index
      final videosSnapshot = await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .get();

      final orderIndex = videosSnapshot.docs.length;

      final video = VideoModel(
        id: videoId,
        playlistId: playlistId,
        youtubeUrl: youtubeUrl,
        videoId: extractedVideoId,
        title: title,
        description: description,
        orderIndex: orderIndex,
        durationSeconds: durationSeconds,
        createdAt: now,
        updatedAt: now,
      );

      // Use batch to atomically create video and increment videoCount
      final batch = firestore.batch();

      // Create video document
      final videoRef = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .doc(videoId);
      batch.set(videoRef, video.toFirestore());

      // Increment playlist videoCount
      final playlistRef = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId);
      batch.update(playlistRef, {
        'videoCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      return video;
    } catch (e) {
      throw Exception('Failed to create video: $e');
    }
  }

  @override
  Future<void> updateVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      // If youtubeUrl is being updated, extract the video ID
      if (updates.containsKey('youtubeUrl')) {
        final youtubeUrl = updates['youtubeUrl'] as String;
        updates['videoId'] = extractYoutubeVideoId(youtubeUrl);
      }

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .doc(videoId)
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update video: $e');
    }
  }

  @override
  Future<void> deleteVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
  }) async {
    try {
      // Use batch to atomically delete video and decrement videoCount
      final batch = firestore.batch();

      // Delete video document
      final videoRef = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .doc(videoId);
      batch.delete(videoRef);

      // Decrement playlist videoCount
      final playlistRef = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId);
      batch.update(playlistRef, {
        'videoCount': FieldValue.increment(-1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete video: $e');
    }
  }

  @override
  Future<void> reorderVideos({
    required String teacherId,
    required String playlistId,
    required List<String> videoIds,
  }) async {
    try {
      // Use batch to update all orderIndex values atomically
      final batch = firestore.batch();

      for (int i = 0; i < videoIds.length; i++) {
        final videoRef = firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId)
            .collection('videos')
            .doc(videoIds[i]);

        batch.update(videoRef, {
          'orderIndex': i,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Update playlist updatedAt
      final playlistRef = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId);
      batch.update(playlistRef, {
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to reorder videos: $e');
    }
  }

  @override
  String extractYoutubeVideoId(String url) {
    // Regular expressions for different YouTube URL formats
    final patterns = [
      // Standard watch URL: https://www.youtube.com/watch?v=VIDEO_ID
      RegExp(r'(?:youtube\.com\/watch\?v=)([a-zA-Z0-9_-]{11})'),
      // Short URL: https://youtu.be/VIDEO_ID
      RegExp(r'(?:youtu\.be\/)([a-zA-Z0-9_-]{11})'),
      // Embed URL: https://www.youtube.com/embed/VIDEO_ID
      RegExp(r'(?:youtube\.com\/embed\/)([a-zA-Z0-9_-]{11})'),
      // URL with additional parameters: https://www.youtube.com/watch?v=VIDEO_ID&feature=...
      RegExp(r'(?:youtube\.com\/watch\?.*v=)([a-zA-Z0-9_-]{11})'),
      // Mobile URL: https://m.youtube.com/watch?v=VIDEO_ID
      RegExp(r'(?:m\.youtube\.com\/watch\?v=)([a-zA-Z0-9_-]{11})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return match.group(1)!;
      }
    }

    // If no pattern matches, throw an exception
    throw ArgumentError('Invalid YouTube URL format: $url');
  }
}
