import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/playlist_model.dart';
import '../models/access_type.dart';

/// Abstract interface for playlist remote data operations
/// Defines all Firestore interactions for playlists
abstract class PlaylistsRemoteDataSource {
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

/// Implementation of PlaylistsRemoteDataSource using FirebaseFirestore
class PlaylistsRemoteDataSourceImpl implements PlaylistsRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  PlaylistsRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query query = firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .orderBy('createdAt', descending: true);

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      query = query.limit(limit);

      final snapshot = await query.get();
      final playlists = snapshot.docs
          .map((doc) => PlaylistModel.fromFirestore(doc))
          .toList();
      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;

      return (playlists, lastDoc);
    } catch (e) {
      throw Exception('Failed to load playlists: $e');
    }
  }

  @override
  Future<PlaylistModel> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  }) async {
    try {
      final playlistId = uuid.v4();
      final now = DateTime.now();

      final playlist = PlaylistModel(
        id: playlistId,
        teacherId: teacherId,
        title: title,
        description: description,
        accessType: accessType,
        selectedGroupIds: selectedGroupIds ?? [],
        price: price,
        thumbnailUrl: thumbnailUrl,
        videoCount: 0,
        createdAt: now,
        updatedAt: now,
      );

      await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .set(playlist.toFirestore());

      return playlist;
    } catch (e) {
      throw Exception('Failed to create playlist: $e');
    }
  }

  @override
  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  ) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update playlist: $e');
    }
  }

  @override
  Future<void> deletePlaylist(String teacherId, String playlistId) async {
    try {
      // Get all videos in the playlist
      final videosSnapshot = await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .collection('videos')
          .get();

      // Create a batch for efficient deletion (batch operations for cascade deletion)
      final batch = firestore.batch();

      // Delete all videos
      for (final doc in videosSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the playlist document
      batch.delete(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId),
      );

      // Commit the batch operation
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete playlist: $e');
    }
  }

  @override
  Future<PlaylistModel> getPlaylistById(
    String teacherId,
    String playlistId,
  ) async {
    try {
      final doc = await firestore
          .collection('teachers')
          .doc(teacherId)
          .collection('playlists')
          .doc(playlistId)
          .get();

      if (!doc.exists) {
        throw Exception('Playlist not found');
      }

      return PlaylistModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to load playlist: $e');
    }
  }

  @override
  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      final playlists = <PlaylistModel>[];

      // Query 1: FREE_FOR_ALL playlists (from all teachers)
      final freeForAllSnapshot = await firestore
          .collectionGroup('playlists')
          .where('accessType', isEqualTo: 'FREE_FOR_ALL')
          .get();

      playlists.addAll(
        freeForAllSnapshot.docs
            .map((doc) => PlaylistModel.fromFirestore(doc)),
      );

      // Query 2: FREE_FOR_ENROLLED playlists where student is enrolled
      if (enrolledGroupIds.isNotEmpty) {
        final freeForEnrolledSnapshot = await firestore
            .collectionGroup('playlists')
            .where('accessType', isEqualTo: 'FREE_FOR_ENROLLED')
            .where('selectedGroupIds', arrayContainsAny: enrolledGroupIds)
            .get();

        playlists.addAll(
          freeForEnrolledSnapshot.docs
              .map((doc) => PlaylistModel.fromFirestore(doc)),
        );

        // Query 3: PAID_FOR_GUESTS_FREE_FOR_ENROLLED where student is enrolled
        final paidForGuestsSnapshot = await firestore
            .collectionGroup('playlists')
            .where('accessType', isEqualTo: 'PAID_FOR_GUESTS_FREE_FOR_ENROLLED')
            .where('selectedGroupIds', arrayContainsAny: enrolledGroupIds)
            .get();

        playlists.addAll(
          paidForGuestsSnapshot.docs
              .map((doc) => PlaylistModel.fromFirestore(doc)),
        );
      }

      // Query 4: Playlists with unlock records for this student
      final unlocksSnapshot = await firestore
          .collection('playlist_unlocks')
          .where('studentId', isEqualTo: studentId)
          .get();

      for (final unlockDoc in unlocksSnapshot.docs) {
        final unlockData = unlockDoc.data();
        final teacherId = unlockData['teacherId'] as String;
        final playlistId = unlockData['playlistId'] as String;

        try {
          final playlistDoc = await firestore
              .collection('teachers')
              .doc(teacherId)
              .collection('playlists')
              .doc(playlistId)
              .get();

          if (playlistDoc.exists) {
            playlists.add(PlaylistModel.fromFirestore(playlistDoc));
          }
        } catch (e) {
          // Skip if playlist no longer exists
          continue;
        }
      }

      // Remove duplicates based on playlist ID
      final uniquePlaylistsMap = {for (var p in playlists) p.id: p};
      return uniquePlaylistsMap.values.toList();
    } catch (e) {
      throw Exception('Failed to load accessible playlists: $e');
    }
  }

  @override
  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      // First, get the playlist to check its access type
      final playlistSnapshot = await firestore
          .collectionGroup('playlists')
          .where(FieldPath.documentId, isEqualTo: playlistId)
          .limit(1)
          .get();

      if (playlistSnapshot.docs.isEmpty) {
        return false;
      }

      final playlist = PlaylistModel.fromFirestore(playlistSnapshot.docs.first);

      // Check access based on access type
      switch (playlist.accessType) {
        case AccessType.FREE_FOR_ALL:
          return true;

        case AccessType.FREE_FOR_ENROLLED:
          return enrolledGroupIds.any(
            (groupId) => playlist.selectedGroupIds.contains(groupId),
          );

        case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
          // Check if enrolled first
          if (enrolledGroupIds.any(
            (groupId) => playlist.selectedGroupIds.contains(groupId),
          )) {
            return true;
          }
          // Check for unlock record
          return await _hasUnlockRecord(studentId, playlistId);

        case AccessType.PAID_FOR_ALL:
          return await _hasUnlockRecord(studentId, playlistId);
      }
    } catch (e) {
      return false;
    }
  }

  /// Helper method to check if an unlock record exists for a student and playlist
  Future<bool> _hasUnlockRecord(String studentId, String playlistId) async {
    // Check 1: Regular unlock records (direct payments)
    final unlockSnapshot = await firestore
        .collection('playlist_unlocks')
        .where('studentId', isEqualTo: studentId)
        .where('playlistId', isEqualTo: playlistId)
        .limit(1)
        .get();

    if (unlockSnapshot.docs.isNotEmpty) {
      return true; // Has direct payment unlock
    }

    // Check 2: Subscription-based access (activation code)
    // ✅ IMPORTANT: Check subscription status and isActive
    final subscriptionSnapshot = await firestore
        .collection('playlist_subscriptions')
        .where('subscriberId', isEqualTo: studentId)
        .where('playlistId', isEqualTo: playlistId)
        .where('status', isEqualTo: 'active') // ✅ Must be active status
        .where('isActive', isEqualTo: true)   // ✅ Must NOT be disabled by teacher
        .limit(1)
        .get();

    return subscriptionSnapshot.docs.isNotEmpty;
  }
}
