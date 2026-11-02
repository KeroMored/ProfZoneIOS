import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ إضافة للـ FieldValue
import '../../domain/repositories/videos_repository.dart';
import 'videos_state.dart';

class VideosCubit extends Cubit<VideosState> {
  final VideosRepository repository;

  VideosCubit({required this.repository}) : super(VideosInitial());

  Future<void> loadVideos({
    required String teacherId,
    required String playlistId,
  }) async {
    emit(VideosLoading());
    try {
      final (videos, lastDoc) = await repository.getVideos(
        teacherId: teacherId,
        playlistId: playlistId,
      );
      emit(VideosLoaded(
        videos: videos,
        hasMore: videos.length >= 20,
        lastDocument: lastDoc,
      ));
    } catch (e) {
      emit(VideosError(e.toString()));
    }
  }

  Future<void> loadMoreVideos({
    required String teacherId,
    required String playlistId,
  }) async {
    final currentState = state;
    if (currentState is! VideosLoaded) return;
    if (!currentState.hasMore) return;

    emit(VideosLoadingMore(currentState.videos));

    try {
      final (newVideos, lastDoc) = await repository.getVideos(
        teacherId: teacherId,
        playlistId: playlistId,
        lastDocument: currentState.lastDocument,
      );

      final allVideos = [...currentState.videos, ...newVideos];
      emit(VideosLoaded(
        videos: allVideos,
        hasMore: newVideos.length >= 20,
        lastDocument: lastDoc,
      ));
    } catch (e) {
      emit(VideosLoaded(
        videos: currentState.videos,
        hasMore: false,
        lastDocument: currentState.lastDocument,
      ));
    }
  }

  Future<void> createVideo({
    required String teacherId,
    required String playlistId,
    required String youtubeUrl,
    required String title,
    required String description,
    int? durationSeconds,
  }) async {
    emit(VideoCreating());
    try {
      final video = await repository.createVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        youtubeUrl: youtubeUrl,
        title: title,
        description: description,
        durationSeconds: durationSeconds,
      );
      emit(VideoCreated(video));
    } catch (e) {
      emit(VideosError(e.toString()));
    }
  }

  Future<void> updateVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required Map<String, dynamic> updates,
  }) async {
    emit(VideoUpdating());
    try {
      await repository.updateVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        videoId: videoId,
        updates: updates,
      );
      emit(VideoUpdated());
    } catch (e) {
      emit(VideosError(e.toString()));
    }
  }

  // ✅ Helper method للتعديل من الشاشة
  Future<void> updateVideoDetails({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required String title,
    required String youtubeUrl,
    required String description,
  }) async {
    final updates = {
      'title': title,
      'youtubeUrl': youtubeUrl,
      'description': description,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await updateVideo(
      teacherId: teacherId,
      playlistId: playlistId,
      videoId: videoId,
      updates: updates,
    );
  }

  Future<void> deleteVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
  }) async {
    emit(VideoDeleting());
    try {
      await repository.deleteVideo(
        teacherId: teacherId,
        playlistId: playlistId,
        videoId: videoId,
      );
      emit(VideoDeleted());
    } catch (e) {
      emit(VideosError(e.toString()));
    }
  }

  Future<void> reorderVideos({
    required String teacherId,
    required String playlistId,
    required List<String> videoIds,
  }) async {
    emit(VideoReordering());
    try {
      await repository.reorderVideos(
        teacherId: teacherId,
        playlistId: playlistId,
        videoIds: videoIds,
      );
      emit(VideoReordered());
    } catch (e) {
      emit(VideosError(e.toString()));
    }
  }

  Future<void> loadVideoForPlayer(List<dynamic> videos, int currentIndex) async {
    if (videos.isEmpty || currentIndex >= videos.length) {
      emit(const VideosError('الفيديو غير موجود'));
      return;
    }

    final currentVideo = videos[currentIndex];
    final nextVideo = (currentIndex + 1 < videos.length) ? videos[currentIndex + 1] : null;

    emit(VideoPlayerReady(
      video: currentVideo,
      nextVideo: nextVideo,
    ));
  }
}
