import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import '../../data/models/playlist_model.dart';

abstract class PlaylistsState extends Equatable {
  const PlaylistsState();

  @override
  List<Object?> get props => [];
}

class PlaylistsInitial extends PlaylistsState {}

class PlaylistsLoading extends PlaylistsState {}

class PlaylistsLoaded extends PlaylistsState {
  final List<PlaylistModel> playlists;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

  const PlaylistsLoaded({
    required this.playlists,
    this.hasMore = true,
    this.lastDocument,
  });

  @override
  List<Object?> get props => [playlists, hasMore, lastDocument];
}

class PlaylistsLoadingMore extends PlaylistsState {
  final List<PlaylistModel> currentPlaylists;

  const PlaylistsLoadingMore(this.currentPlaylists);

  @override
  List<Object?> get props => [currentPlaylists];
}

class PlaylistsError extends PlaylistsState {
  final String message;

  const PlaylistsError(this.message);

  @override
  List<Object?> get props => [message];
}

class PlaylistCreating extends PlaylistsState {}

class PlaylistCreated extends PlaylistsState {
  final PlaylistModel playlist;

  const PlaylistCreated(this.playlist);

  @override
  List<Object?> get props => [playlist];
}

class PlaylistUpdating extends PlaylistsState {}

class PlaylistUpdated extends PlaylistsState {}

class PlaylistDeleting extends PlaylistsState {}

class PlaylistDeleted extends PlaylistsState {}

class PlaylistDetailLoaded extends PlaylistsState {
  final PlaylistModel playlist;
  final bool isUnlocked;

  const PlaylistDetailLoaded({
    required this.playlist,
    this.isUnlocked = false,
  });

  @override
  List<Object?> get props => [playlist, isUnlocked];
}
