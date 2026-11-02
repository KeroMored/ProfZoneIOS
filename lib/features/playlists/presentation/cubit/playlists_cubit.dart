import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ إضافة للـ FieldValue
import '../../domain/repositories/playlists_repository.dart';
import '../../domain/repositories/unlocks_repository.dart';
import '../../data/models/access_type.dart';
import 'playlists_state.dart';

class PlaylistsCubit extends Cubit<PlaylistsState> {
  final PlaylistsRepository playlistsRepository;
  final UnlocksRepository unlocksRepository;

  PlaylistsCubit({
    required this.playlistsRepository,
    required this.unlocksRepository,
  }) : super(PlaylistsInitial());

  Future<void> loadTeacherPlaylists(String teacherId) async {
    emit(PlaylistsLoading());
    try {
      final (playlists, lastDoc) = await playlistsRepository.getTeacherPlaylists(
        teacherId: teacherId,
      );
      emit(PlaylistsLoaded(
        playlists: playlists,
        hasMore: playlists.length >= 20,
        lastDocument: lastDoc,
      ));
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  Future<void> loadMorePlaylists(String teacherId) async {
    final currentState = state;
    if (currentState is! PlaylistsLoaded) return;
    if (!currentState.hasMore) return;

    emit(PlaylistsLoadingMore(currentState.playlists));

    try {
      final (newPlaylists, lastDoc) = await playlistsRepository.getTeacherPlaylists(
        teacherId: teacherId,
        lastDocument: currentState.lastDocument,
      );

      final allPlaylists = [...currentState.playlists, ...newPlaylists];
      emit(PlaylistsLoaded(
        playlists: allPlaylists,
        hasMore: newPlaylists.length >= 20,
        lastDocument: lastDoc,
      ));
    } catch (e) {
      emit(PlaylistsLoaded(
        playlists: currentState.playlists,
        hasMore: false,
        lastDocument: currentState.lastDocument,
      ));
    }
  }

  Future<void> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  }) async {
    emit(PlaylistCreating());
    try {
      final playlist = await playlistsRepository.createPlaylist(
        teacherId: teacherId,
        title: title,
        description: description,
        accessType: accessType,
        selectedGroupIds: selectedGroupIds,
        price: price,
        thumbnailUrl: thumbnailUrl,
      );
      emit(PlaylistCreated(playlist));
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  ) async {
    emit(PlaylistUpdating());
    try {
      await playlistsRepository.updatePlaylist(teacherId, playlistId, updates);
      emit(PlaylistUpdated());
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  // ✅ Helper method للتعديل من الشاشة
  Future<void> updatePlaylistDetails({
    required String teacherId,
    required String playlistId,
    required String title,
    required String description,
    required AccessType accessType,
    required double price,
  }) async {
    final updates = {
      'title': title,
      'description': description,
      'accessType': accessType.name,
      'price': price,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await updatePlaylist(teacherId, playlistId, updates);
  }

  Future<void> deletePlaylist(String teacherId, String playlistId) async {
    emit(PlaylistDeleting());
    try {
      await playlistsRepository.deletePlaylist(teacherId, playlistId);
      emit(PlaylistDeleted());
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  Future<void> loadPlaylistById(String teacherId, String playlistId) async {
    emit(PlaylistsLoading());
    try {
      final playlist = await playlistsRepository.getPlaylistById(teacherId, playlistId);
      emit(PlaylistDetailLoaded(playlist: playlist));
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  Future<void> loadAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  }) async {
    emit(PlaylistsLoading());
    try {
      final playlists = await playlistsRepository.getAccessiblePlaylists(
        studentId: studentId,
        enrolledGroupIds: enrolledGroupIds,
      );
      emit(PlaylistsLoaded(
        playlists: playlists,
        hasMore: false,
      ));
    } catch (e) {
      emit(PlaylistsError(e.toString()));
    }
  }

  Future<void> checkAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      final hasAccess = await playlistsRepository.hasAccess(
        studentId: studentId,
        playlistId: playlistId,
        enrolledGroupIds: enrolledGroupIds,
      );
      // This can be used in combination with loadPlaylistById
      final currentState = state;
      if (currentState is PlaylistDetailLoaded) {
        emit(PlaylistDetailLoaded(
          playlist: currentState.playlist,
          isUnlocked: hasAccess,
        ));
      }
    } catch (e) {
      // Silent fail for access check
    }
  }
}
