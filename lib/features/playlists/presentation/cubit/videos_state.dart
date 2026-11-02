import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import '../../data/models/video_model.dart';

abstract class VideosState extends Equatable {
  const VideosState();

  @override
  List<Object?> get props => [];
}

class VideosInitial extends VideosState {}

class VideosLoading extends VideosState {}

class VideosLoaded extends VideosState {
  final List<VideoModel> videos;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

  const VideosLoaded({
    required this.videos,
    this.hasMore = true,
    this.lastDocument,
  });

  @override
  List<Object?> get props => [videos, hasMore, lastDocument];
}

class VideosLoadingMore extends VideosState {
  final List<VideoModel> currentVideos;

  const VideosLoadingMore(this.currentVideos);

  @override
  List<Object?> get props => [currentVideos];
}

class VideosError extends VideosState {
  final String message;

  const VideosError(this.message);

  @override
  List<Object?> get props => [message];
}

class VideoCreating extends VideosState {}

class VideoCreated extends VideosState {
  final VideoModel video;

  const VideoCreated(this.video);

  @override
  List<Object?> get props => [video];
}

class VideoUpdating extends VideosState {}

class VideoUpdated extends VideosState {}

class VideoDeleting extends VideosState {}

class VideoDeleted extends VideosState {}

class VideoReordering extends VideosState {}

class VideoReordered extends VideosState {}

class VideoPlayerReady extends VideosState {
  final VideoModel video;
  final VideoModel? nextVideo;

  const VideoPlayerReady({
    required this.video,
    this.nextVideo,
  });

  @override
  List<Object?> get props => [video, nextVideo];
}
