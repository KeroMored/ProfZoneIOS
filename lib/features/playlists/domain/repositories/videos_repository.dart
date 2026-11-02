import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/video_model.dart';

/// Repository interface for video operations
/// Follows Clean Architecture by defining the contract in the domain layer
abstract class VideosRepository {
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
