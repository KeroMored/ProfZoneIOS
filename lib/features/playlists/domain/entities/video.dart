import 'package:equatable/equatable.dart';

/// Video Entity
/// Pure domain representation of a video within a playlist
/// Contains no framework dependencies, used for business logic
class Video extends Equatable {
  final String id;
  final String playlistId;
  final String youtubeUrl;
  final String videoId; // Extracted YouTube video ID
  final String title;
  final String description;
  final int orderIndex;
  final int? durationSeconds;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Video({
    required this.id,
    required this.playlistId,
    required this.youtubeUrl,
    required this.videoId,
    required this.title,
    required this.description,
    required this.orderIndex,
    this.durationSeconds,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Format duration from seconds to human-readable string (e.g., "5:30", "1:23:45")
  String get formattedDuration {
    if (durationSeconds == null) return '--:--';
    
    final duration = Duration(seconds: durationSeconds!);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
  }

  /// Check if this is the first video in a playlist
  bool get isFirst => orderIndex == 0;

  Video copyWith({
    String? id,
    String? playlistId,
    String? youtubeUrl,
    String? videoId,
    String? title,
    String? description,
    int? orderIndex,
    int? durationSeconds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Video(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      videoId: videoId ?? this.videoId,
      title: title ?? this.title,
      description: description ?? this.description,
      orderIndex: orderIndex ?? this.orderIndex,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        playlistId,
        youtubeUrl,
        videoId,
        title,
        description,
        orderIndex,
        durationSeconds,
        createdAt,
        updatedAt,
      ];
}
