import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class VideoModel extends Equatable {
  final String id;
  final String playlistId;
  final String youtubeUrl;
  final String videoId;
  final String title;
  final String description;
  final int orderIndex;
  final int? durationSeconds;
  final String? teacherName;
  final int? viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VideoModel({
    required this.id,
    required this.playlistId,
    required this.youtubeUrl,
    required this.videoId,
    required this.title,
    required this.description,
    required this.orderIndex,
    this.durationSeconds,
    this.teacherName,
    this.viewCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VideoModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VideoModel(
      id: doc.id,
      playlistId: data['playlistId'] as String,
      youtubeUrl: data['youtubeUrl'] as String,
      videoId: data['videoId'] as String,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      orderIndex: data['orderIndex'] as int,
      durationSeconds: data['durationSeconds'] as int?,
      teacherName: data['teacherName'] as String?,
      viewCount: data['viewCount'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'playlistId': playlistId,
      'youtubeUrl': youtubeUrl,
      'videoId': videoId,
      'title': title,
      'description': description,
      'orderIndex': orderIndex,
      'durationSeconds': durationSeconds,
      'teacherName': teacherName,
      'viewCount': viewCount ?? 0,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  VideoModel copyWith({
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
    return VideoModel(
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
        teacherName,
        viewCount,
        createdAt,
        updatedAt,
      ];
}
