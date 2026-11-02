import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/access_type.dart';

/// Repository interface for playlist operations
/// Follows Clean Architecture by defining the contract in the domain layer
abstract class PlaylistsRepository {
  /// Fetch teacher's playlists with pagination
  /// Returns tuple of (playlists list, last document snapshot for cursor)
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });

  /// Create a new playlist for a teacher
  Future<PlaylistModel> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  });

  /// Update an existing playlist
  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  );

  /// Delete a playlist and all its videos (batch operation)
  Future<void> deletePlaylist(String teacherId, String playlistId);

  /// Get a single playlist by ID
  Future<PlaylistModel> getPlaylistById(String teacherId, String playlistId);

  /// Get all playlists accessible to a student based on access control rules
  /// Includes: FREE_FOR_ALL, enrolled groups, and unlocked playlists
  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  });

  /// Check if a student has access to a specific playlist
  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  });
}
