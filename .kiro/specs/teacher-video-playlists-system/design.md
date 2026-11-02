# Design Document: Teacher Video Playlists System

## 1. Introduction

### 1.1 Purpose
This document provides the technical design for the Teacher Video Playlists System, a feature that enables teachers to create, manage, and distribute educational video content through organized playlists with flexible access control mechanisms. The system integrates YouTube video streaming with four access types (free for all, free for enrolled students, paid for guests/free for enrolled, paid for all) and a manual unlock system for paid content.

### 1.2 Scope
The design covers:
- Clean Architecture implementation with Repository → RemoteDataSource pattern
- Cubit-based state management
- Firestore data structures and access patterns
- YouTube video integration
- Pagination and caching strategies
- Access control algorithms
- Security rules
- UI component architecture

### 1.3 Design Language
All code examples in this document are written in **Dart** to match the existing Flutter project patterns analyzed from the codebase.

---

## 2. System Architecture

### 2.1 Architecture Overview

The system follows Clean Architecture principles with clear separation of concerns:

```
Presentation Layer (UI + State Management)
├── Screens (PlaylistsScreen, VideoPlayerScreen, ManagePlaylistScreen)
├── Widgets (PlaylistCard, VideoCard, AccessControlBadge)
└── Cubits (PlaylistsCubit, VideosCubit, UnlocksCubit)
    ↓
Domain Layer (Business Logic)
├── Entities (Playlist, Video, UnlockRecord)
├── Repositories (Interfaces)
└── Use Cases (implicit in Cubit methods)
    ↓
Data Layer (Data Access)
├── Models (PlaylistModel, VideoModel, UnlockRecordModel)
├── Data Sources (PlaylistsRemoteDataSource)
└── Repositories (Implementations)
    ↓
External Services
├── Firestore (Database)
└── YouTube Player (Video Streaming)
```

### 2.2 Folder Structure

Following the existing project patterns:

```
lib/features/playlists/
├── data/
│   ├── models/
│   │   ├── playlist_model.dart
│   │   ├── video_model.dart
│   │   └── unlock_record_model.dart
│   ├── datasources/
│   │   ├── playlists_remote_datasource.dart
│   │   └── unlocks_remote_datasource.dart
│   └── repositories/
│       ├── playlists_repository_impl.dart
│       └── unlocks_repository_impl.dart
├── domain/
│   ├── entities/
│   │   ├── playlist.dart
│   │   ├── video.dart
│   │   └── unlock_record.dart
│   └── repositories/
│       ├── playlists_repository.dart
│       └── unlocks_repository.dart
└── presentation/
    ├── screens/
    │   ├── teacher_playlists_screen.dart
    │   ├── student_playlists_screen.dart
    │   ├── manage_playlist_screen.dart
    │   ├── playlist_videos_screen.dart
    │   ├── video_player_screen.dart
    │   └── unlock_management_screen.dart
    ├── widgets/
    │   ├── playlist_card.dart
    │   ├── video_card.dart
    │   ├── access_control_badge.dart
    │   ├── unlock_dialog.dart
    │   └── playlist_form.dart
    └── cubit/
        ├── playlists_cubit.dart
        ├── playlists_state.dart
        ├── videos_cubit.dart
        ├── videos_state.dart
        ├── unlocks_cubit.dart
        └── unlocks_state.dart
```

---

## 3. Data Models

### 3.1 Access Type Enum

```dart
enum AccessType {
  FREE_FOR_ALL,
  FREE_FOR_ENROLLED,
  PAID_FOR_GUESTS_FREE_FOR_ENROLLED,
  PAID_FOR_ALL,
}

extension AccessTypeExtension on AccessType {
  String get displayName {
    switch (this) {
      case AccessType.FREE_FOR_ALL:
        return 'مجاني للجميع';
      case AccessType.FREE_FOR_ENROLLED:
        return 'مجاني للطلاب المسجلين';
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return 'مدفوع للزوار، مجاني للطلاب';
      case AccessType.PAID_FOR_ALL:
        return 'مدفوع للجميع';
    }
  }

  bool get requiresGroups {
    return this == AccessType.FREE_FOR_ENROLLED ||
        this == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED;
  }

  bool get requiresPrice {
    return this == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
        this == AccessType.PAID_FOR_ALL;
  }

  bool get isPaid {
    return this == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
        this == AccessType.PAID_FOR_ALL;
  }

  String toFirestore() {
    return toString().split('.').last;
  }

  static AccessType fromFirestore(String value) {
    return AccessType.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => AccessType.FREE_FOR_ALL,
    );
  }
}
```

### 3.2 Playlist Model

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class PlaylistModel extends Equatable {
  final String id;
  final String teacherId;
  final String title;
  final String description;
  final AccessType accessType;
  final List<String> selectedGroupIds;
  final double? price;
  final String? thumbnailUrl;
  final int videoCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PlaylistModel({
    required this.id,
    required this.teacherId,
    required this.title,
    required this.description,
    required this.accessType,
    this.selectedGroupIds = const [],
    this.price,
    this.thumbnailUrl,
    this.videoCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PlaylistModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PlaylistModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      accessType: AccessTypeExtension.fromFirestore(data['accessType'] as String),
      selectedGroupIds: List<String>.from(data['selectedGroupIds'] ?? []),
      price: (data['price'] as num?)?.toDouble(),
      thumbnailUrl: data['thumbnailUrl'] as String?,
      videoCount: data['videoCount'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'title': title,
      'description': description,
      'accessType': accessType.toFirestore(),
      'selectedGroupIds': selectedGroupIds,
      'price': price,
      'thumbnailUrl': thumbnailUrl,
      'videoCount': videoCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  PlaylistModel copyWith({
    String? id,
    String? teacherId,
    String? title,
    String? description,
    AccessType? accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
    int? videoCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      title: title ?? this.title,
      description: description ?? this.description,
      accessType: accessType ?? this.accessType,
      selectedGroupIds: selectedGroupIds ?? this.selectedGroupIds,
      price: price ?? this.price,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      videoCount: videoCount ?? this.videoCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        title,
        description,
        accessType,
        selectedGroupIds,
        price,
        thumbnailUrl,
        videoCount,
        createdAt,
        updatedAt,
      ];
}
```

### 3.3 Video Model

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class VideoModel extends Equatable {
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

  const VideoModel({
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

  factory VideoModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VideoModel(
      id: doc.id,
      playlistId: data['playlistId'] as String,
      youtubeUrl: data['youtubeUrl'] as String,
      videoId: data['videoId'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      orderIndex: data['orderIndex'] as int,
      durationSeconds: data['durationSeconds'] as int?,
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
        createdAt,
        updatedAt,
      ];
}
```

### 3.4 Unlock Record Model

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum PaymentMethod {
  CASH,
  INSTAPAY,
  OTHER,
}

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.CASH:
        return 'كاش';
      case PaymentMethod.INSTAPAY:
        return 'إنستاباي';
      case PaymentMethod.OTHER:
        return 'أخرى';
    }
  }

  String toFirestore() {
    return toString().split('.').last;
  }

  static PaymentMethod fromFirestore(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => PaymentMethod.OTHER,
    );
  }
}

class UnlockRecordModel extends Equatable {
  final String id;
  final String teacherId;
  final String playlistId;
  final String studentId;
  final DateTime unlockedAt;
  final PaymentMethod paymentMethod;
  final String? notes;

  const UnlockRecordModel({
    required this.id,
    required this.teacherId,
    required this.playlistId,
    required this.studentId,
    required this.unlockedAt,
    required this.paymentMethod,
    this.notes,
  });

  factory UnlockRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UnlockRecordModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      playlistId: data['playlistId'] as String,
      studentId: data['studentId'] as String,
      unlockedAt: (data['unlockedAt'] as Timestamp).toDate(),
      paymentMethod: PaymentMethodExtension.fromFirestore(
        data['paymentMethod'] as String,
      ),
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'playlistId': playlistId,
      'studentId': studentId,
      'unlockedAt': Timestamp.fromDate(unlockedAt),
      'paymentMethod': paymentMethod.toFirestore(),
      'notes': notes,
    };
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        playlistId,
        studentId,
        unlockedAt,
        paymentMethod,
        notes,
      ];
}
```

---

## 4. State Management

### 4.1 Playlists State

```dart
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
  final bool isUnlocked; // For student view

  const PlaylistDetailLoaded({
    required this.playlist,
    this.isUnlocked = false,
  });

  @override
  List<Object?> get props => [playlist, isUnlocked];
}
```

### 4.2 Videos State

```dart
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
```

### 4.3 Unlocks State

```dart
import 'package:equatable/equatable.dart';
import '../../data/models/unlock_record_model.dart';

abstract class UnlocksState extends Equatable {
  const UnlocksState();

  @override
  List<Object?> get props => [];
}

class UnlocksInitial extends UnlocksState {}

class UnlocksLoading extends UnlocksState {}

class UnlocksLoaded extends UnlocksState {
  final List<UnlockRecordModel> unlocks;

  const UnlocksLoaded(this.unlocks);

  @override
  List<Object?> get props => [unlocks];
}

class UnlocksError extends UnlocksState {
  final String message;

  const UnlocksError(this.message);

  @override
  List<Object?> get props => [message];
}

class UnlockCreating extends UnlocksState {}

class UnlockCreated extends UnlocksState {
  final UnlockRecordModel unlock;

  const UnlockCreated(this.unlock);

  @override
  List<Object?> get props => [unlock];
}

class UnlockDeleting extends UnlocksState {}

class UnlockDeleted extends UnlocksState {}
```

---

## 5. Data Access Layer

### 5.1 Playlists Remote Data Source

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/playlist_model.dart';
import '../models/video_model.dart';

abstract class PlaylistsRemoteDataSource {
  // Teacher operations
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });

  Future<PlaylistModel> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  });

  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  );

  Future<void> deletePlaylist(String teacherId, String playlistId);

  Future<PlaylistModel> getPlaylistById(String teacherId, String playlistId);

  // Student operations
  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  });

  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  });
}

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

      // Create a batch for efficient deletion
      final batch = firestore.batch();

      // Delete all videos
      for (final doc in videosSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the playlist
      batch.delete(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId),
      );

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

  Future<bool> _hasUnlockRecord(String studentId, String playlistId) async {
    final unlockSnapshot = await firestore
        .collection('playlist_unlocks')
        .where('studentId', isEqualTo: studentId)
        .where('playlistId', isEqualTo: playlistId)
        .limit(1)
        .get();

    return unlockSnapshot.docs.isNotEmpty;
  }
}
```

### 5.2 Videos Remote Data Source

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/video_model.dart';

abstract class VideosRemoteDataSource {
  Future<(List<VideoModel>, DocumentSnapshot?)> getVideos({
    required String teacherId,
    required String playlistId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });

  Future<VideoModel> createVideo({
    required String teacherId,
    required String playlistId,
    required String youtubeUrl,
    required String title,
    required String description,
    int? durationSeconds,
  });

  Future<void> updateVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
    required Map<String, dynamic> updates,
  });

  Future<void> deleteVideo({
    required String teacherId,
    required String playlistId,
    required String videoId,
  });

  Future<void> reorderVideos({
    required String teacherId,
    required String playlistId,
    required List<String> videoIds,
  });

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

      // Use batch for atomic operations
      final batch = firestore.batch();

      // Create video
      batch.set(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId)
            .collection('videos')
            .doc(videoId),
        video.toFirestore(),
      );

      // Increment playlist video count
      batch.update(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId),
        {
          'videoCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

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
      // If youtubeUrl is updated, extract and update videoId as well
      if (updates.containsKey('youtubeUrl')) {
        updates['videoId'] = extractYoutubeVideoId(updates['youtubeUrl']);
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
      final batch = firestore.batch();

      // Delete video
      batch.delete(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId)
            .collection('videos')
            .doc(videoId),
      );

      // Decrement playlist video count
      batch.update(
        firestore
            .collection('teachers')
            .doc(teacherId)
            .collection('playlists')
            .doc(playlistId),
        {
          'videoCount': FieldValue.increment(-1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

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
      final batch = firestore.batch();

      for (int i = 0; i < videoIds.length; i++) {
        batch.update(
          firestore
              .collection('teachers')
              .doc(teacherId)
              .collection('playlists')
              .doc(playlistId)
              .collection('videos')
              .doc(videoIds[i]),
          {
            'orderIndex': i,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to reorder videos: $e');
    }
  }

  @override
  String extractYoutubeVideoId(String url) {
    // Patterns for different YouTube URL formats
    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/v/([a-zA-Z0-9_-]{11})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return match.group(1)!;
      }
    }

    throw Exception('Invalid YouTube URL format');
  }
}
```

### 5.3 Unlocks Remote Data Source

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/unlock_record_model.dart';

abstract class UnlocksRemoteDataSource {
  Future<UnlockRecordModel> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  });

  Future<void> deleteUnlock(String unlockId);

  Future<List<UnlockRecordModel>> getPlaylistUnlocks(String playlistId);

  Future<List<UnlockRecordModel>> getStudentUnlocks(String studentId);
}

class UnlocksRemoteDataSourceImpl implements UnlocksRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  UnlocksRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<UnlockRecordModel> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    try {
      final unlockId = uuid.v4();
      final now = DateTime.now();

      final unlock = UnlockRecordModel(
        id: unlockId,
        teacherId: teacherId,
        playlistId: playlistId,
        studentId: studentId,
        unlockedAt: now,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      await firestore
          .collection('playlist_unlocks')
          .doc(unlockId)
          .set(unlock.toFirestore());

      return unlock;
    } catch (e) {
      throw Exception('Failed to create unlock: $e');
    }
  }

  @override
  Future<void> deleteUnlock(String unlockId) async {
    try {
      await firestore.collection('playlist_unlocks').doc(unlockId).delete();
    } catch (e) {
      throw Exception('Failed to delete unlock: $e');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getPlaylistUnlocks(String playlistId) async {
    try {
      final snapshot = await firestore
          .collection('playlist_unlocks')
          .where('playlistId', isEqualTo: playlistId)
          .orderBy('unlockedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => UnlockRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load playlist unlocks: $e');
    }
  }

  @override
  Future<List<UnlockRecordModel>> getStudentUnlocks(String studentId) async {
    try {
      final snapshot = await firestore
          .collection('playlist_unlocks')
          .where('studentId', isEqualTo: studentId)
          .orderBy('unlockedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => UnlockRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load student unlocks: $e');
    }
  }
}
```

---

## 6. Repository Layer

### 6.1 Playlists Repository Interface

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/playlist_model.dart';

abstract class PlaylistsRepository {
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });

  Future<PlaylistModel> createPlaylist({
    required String teacherId,
    required String title,
    required String description,
    required AccessType accessType,
    List<String>? selectedGroupIds,
    double? price,
    String? thumbnailUrl,
  });

  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  );

  Future<void> deletePlaylist(String teacherId, String playlistId);

  Future<PlaylistModel> getPlaylistById(String teacherId, String playlistId);

  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  });

  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  });
}
```

### 6.2 Repository Implementation

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/playlists_repository.dart';
import '../datasources/playlists_remote_datasource.dart';
import '../models/playlist_model.dart';

class PlaylistsRepositoryImpl implements PlaylistsRepository {
  final PlaylistsRemoteDataSource remoteDataSource;

  PlaylistsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<(List<PlaylistModel>, DocumentSnapshot?)> getTeacherPlaylists({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      return await remoteDataSource.getTeacherPlaylists(
        teacherId: teacherId,
        limit: limit,
        lastDocument: lastDocument,
      );
    } catch (e) {
      throw Exception('Repository: Failed to load playlists - $e');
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
      // Validation
      if (title.isEmpty || title.length > 100) {
        throw Exception('Title must be between 1 and 100 characters');
      }
      if (description.length > 500) {
        throw Exception('Description must not exceed 500 characters');
      }
      if (accessType.requiresGroups &&
          (selectedGroupIds == null || selectedGroupIds.isEmpty)) {
        throw Exception('At least one group must be selected for this access type');
      }
      if (accessType.requiresPrice && (price == null || price <= 0)) {
        throw Exception('Price must be greater than zero for paid access');
      }

      return await remoteDataSource.createPlaylist(
        teacherId: teacherId,
        title: title,
        description: description,
        accessType: accessType,
        selectedGroupIds: selectedGroupIds,
        price: price,
        thumbnailUrl: thumbnailUrl,
      );
    } catch (e) {
      throw Exception('Repository: Failed to create playlist - $e');
    }
  }

  @override
  Future<void> updatePlaylist(
    String teacherId,
    String playlistId,
    Map<String, dynamic> updates,
  ) async {
    try {
      // Validation if title is being updated
      if (updates.containsKey('title')) {
        final title = updates['title'] as String;
        if (title.isEmpty || title.length > 100) {
          throw Exception('Title must be between 1 and 100 characters');
        }
      }

      // Validation if description is being updated
      if (updates.containsKey('description')) {
        final description = updates['description'] as String;
        if (description.length > 500) {
          throw Exception('Description must not exceed 500 characters');
        }
      }

      await remoteDataSource.updatePlaylist(teacherId, playlistId, updates);
    } catch (e) {
      throw Exception('Repository: Failed to update playlist - $e');
    }
  }

  @override
  Future<void> deletePlaylist(String teacherId, String playlistId) async {
    try {
      await remoteDataSource.deletePlaylist(teacherId, playlistId);
    } catch (e) {
      throw Exception('Repository: Failed to delete playlist - $e');
    }
  }

  @override
  Future<PlaylistModel> getPlaylistById(
    String teacherId,
    String playlistId,
  ) async {
    try {
      return await remoteDataSource.getPlaylistById(teacherId, playlistId);
    } catch (e) {
      throw Exception('Repository: Failed to load playlist - $e');
    }
  }

  @override
  Future<List<PlaylistModel>> getAccessiblePlaylists({
    required String studentId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      return await remoteDataSource.getAccessiblePlaylists(
        studentId: studentId,
        enrolledGroupIds: enrolledGroupIds,
      );
    } catch (e) {
      throw Exception('Repository: Failed to load accessible playlists - $e');
    }
  }

  @override
  Future<bool> hasAccess({
    required String studentId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      return await remoteDataSource.hasAccess(
        studentId: studentId,
        playlistId: playlistId,
        enrolledGroupIds: enrolledGroupIds,
      );
    } catch (e) {
      return false;
    }
  }
}
```

---

## 7. Access Control Algorithm

### 7.1 Access Determination Logic

```dart
/// Access Control Decision Tree
///
/// For a given student and playlist, determine if access is granted:
///
/// 1. Load playlist metadata (accessType, selectedGroupIds, price)
/// 2. Load student's enrolled group IDs
/// 3. Apply decision logic:
///
/// IF accessType == FREE_FOR_ALL:
///   GRANT access
///
/// IF accessType == FREE_FOR_ENROLLED:
///   IF student is member of ANY selectedGroupIds:
///     GRANT access
///   ELSE:
///     DENY access (show enrollment required message)
///
/// IF accessType == PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
///   IF student is member of ANY selectedGroupIds:
///     GRANT access
///   ELSE IF unlock record exists for (studentId, playlistId):
///     GRANT access
///   ELSE:
///     DENY access (show payment required with price)
///
/// IF accessType == PAID_FOR_ALL:
///   IF unlock record exists for (studentId, playlistId):
///     GRANT access
///   ELSE:
///     DENY access (show payment required with price)

class AccessControlService {
  final PlaylistsRepository playlistsRepository;
  final UnlocksRepository unlocksRepository;

  AccessControlService({
    required this.playlistsRepository,
    required this.unlocksRepository,
  });

  Future<AccessDecision> checkAccess({
    required String studentId,
    required String teacherId,
    required String playlistId,
    required List<String> enrolledGroupIds,
  }) async {
    try {
      final playlist = await playlistsRepository.getPlaylistById(
        teacherId,
        playlistId,
      );

      switch (playlist.accessType) {
        case AccessType.FREE_FOR_ALL:
          return AccessDecision.granted();

        case AccessType.FREE_FOR_ENROLLED:
          final isEnrolled = enrolledGroupIds.any(
            (groupId) => playlist.selectedGroupIds.contains(groupId),
          );
          if (isEnrolled) {
            return AccessDecision.granted();
          } else {
            return AccessDecision.deniedEnrollmentRequired();
          }

        case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
          // Check enrollment first
          final isEnrolled = enrolledGroupIds.any(
            (groupId) => playlist.selectedGroupIds.contains(groupId),
          );
          if (isEnrolled) {
            return AccessDecision.granted();
          }

          // Check unlock record
          final hasUnlock = await playlistsRepository.hasAccess(
            studentId: studentId,
            playlistId: playlistId,
            enrolledGroupIds: enrolledGroupIds,
          );
          if (hasUnlock) {
            return AccessDecision.granted();
          }

          return AccessDecision.deniedPaymentRequired(playlist.price ?? 0.0);

        case AccessType.PAID_FOR_ALL:
          final hasUnlock = await playlistsRepository.hasAccess(
            studentId: studentId,
            playlistId: playlistId,
            enrolledGroupIds: enrolledGroupIds,
          );
          if (hasUnlock) {
            return AccessDecision.granted();
          }

          return AccessDecision.deniedPaymentRequired(playlist.price ?? 0.0);
      }
    } catch (e) {
      return AccessDecision.error('Failed to check access: $e');
    }
  }
}

class AccessDecision {
  final bool isGranted;
  final String? denialReason;
  final double? requiredPrice;
  final String? errorMessage;

  AccessDecision._({
    required this.isGranted,
    this.denialReason,
    this.requiredPrice,
    this.errorMessage,
  });

  factory AccessDecision.granted() {
    return AccessDecision._(isGranted: true);
  }

  factory AccessDecision.deniedEnrollmentRequired() {
    return AccessDecision._(
      isGranted: false,
      denialReason: 'يجب أن تكون طالباً مسجلاً للوصول لهذه القائمة',
    );
  }

  factory AccessDecision.deniedPaymentRequired(double price) {
    return AccessDecision._(
      isGranted: false,
      denialReason: 'هذه القائمة تتطلب الدفع للوصول',
      requiredPrice: price,
    );
  }

  factory AccessDecision.error(String message) {
    return AccessDecision._(
      isGranted: false,
      errorMessage: message,
    );
  }
}
```

---

## 8. Navigation Integration

### 8.1 Teacher Dashboard Tab Addition

Modify `lib/features/home/presentation/widgets/teacher/teacher_bottom_nav.dart`:

```dart
// Add sixth tab for Playlists
BottomNavigationBarItem(
  icon: Icon(Icons.video_library),
  activeIcon: Icon(Icons.video_library),
  label: 'الفيديوهات',
),
```

### 8.2 Router Configuration

Add routes in `lib/config/routes/app_router.dart`:

```dart
// Teacher playlists management
GoRoute(
  path: '/teacher-playlists/:teacherId',
  builder: (context, state) {
    final teacherId = state.pathParameters['teacherId']!;
    return TeacherPlaylistsScreen(teacherId: teacherId);
  },
),

// Student playlists view
GoRoute(
  path: '/student-playlists/:studentId',
  builder: (context, state) {
    final studentId = state.pathParameters['studentId']!;
    return StudentPlaylistsScreen(studentId: studentId);
  },
),

// Playlist videos
GoRoute(
  path: '/playlist-videos/:teacherId/:playlistId',
  builder: (context, state) {
    final teacherId = state.pathParameters['teacherId']!;
    final playlistId = state.pathParameters['playlistId']!;
    final extra = state.extra as Map<String, dynamic>?;
    final isStudent = extra?['isStudent'] ?? false;
    
    return PlaylistVideosScreen(
      teacherId: teacherId,
      playlistId: playlistId,
      isStudent: isStudent,
    );
  },
),

// Video player
GoRoute(
  path: '/video-player/:videoId',
  builder: (context, state) {
    final videoId = state.pathParameters['videoId']!;
    final extra = state.extra as Map<String, dynamic>;
    final video = extra['video'] as VideoModel;
    final nextVideo = extra['nextVideo'] as VideoModel?;
    
    return VideoPlayerScreen(
      video: video,
      nextVideo: nextVideo,
    );
  },
),

// Unlock management
GoRoute(
  path: '/unlock-management/:teacherId/:playlistId',
  builder: (context, state) {
    final teacherId = state.pathParameters['teacherId']!;
    final playlistId = state.pathParameters['playlistId']!;
    final extra = state.extra as Map<String, dynamic>;
    final playlist = extra['playlist'] as PlaylistModel;
    
    return UnlockManagementScreen(
      teacherId: teacherId,
      playlist: playlist,
    );
  },
),
```

---

## 9. UI Components

### 9.1 Playlist Card Widget

```dart
import 'package:flutter/material.dart';
import '../../data/models/playlist_model.dart';

class PlaylistCard extends StatelessWidget {
  final PlaylistModel playlist;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isLocked;
  final bool showActions;

  const PlaylistCard({
    super.key,
    required this.playlist,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.isLocked = false,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: playlist.thumbnailUrl != null
                      ? Image.network(
                          playlist.thumbnailUrl!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),
                // Access badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: AccessControlBadge(
                    accessType: playlist.accessType,
                    isLocked: isLocked,
                    price: playlist.price,
                  ),
                ),
                // Lock overlay
                if (isLocked)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.lock,
                          size: 48,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    playlist.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.play_circle_outline,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${playlist.videoCount} فيديو',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const Spacer(),
                      if (showActions) ...[
                        if (onEdit != null)
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: onEdit,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        if (onDelete != null)
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20),
                            color: Colors.red,
                            onPressed: onDelete,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 150,
      width: double.infinity,
      color: Colors.grey[300],
      child: const Icon(
        Icons.video_library,
        size: 48,
        color: Colors.grey,
      ),
    );
  }
}
```

### 9.2 Access Control Badge Widget

```dart
import 'package:flutter/material.dart';
import '../../data/models/playlist_model.dart';

class AccessControlBadge extends StatelessWidget {
  final AccessType accessType;
  final bool isLocked;
  final double? price;

  const AccessControlBadge({
    super.key,
    required this.accessType,
    this.isLocked = false,
    this.price,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getBackgroundColor().withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getIcon(),
            size: 14,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            _getLabel(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Color _getBackgroundColor() {
    if (isLocked) return Colors.red;

    switch (accessType) {
      case AccessType.FREE_FOR_ALL:
        return Colors.green;
      case AccessType.FREE_FOR_ENROLLED:
        return Colors.blue;
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return Colors.orange;
      case AccessType.PAID_FOR_ALL:
        return Colors.purple;
    }
  }

  IconData _getIcon() {
    if (isLocked) return Icons.lock;

    switch (accessType) {
      case AccessType.FREE_FOR_ALL:
        return Icons.public;
      case AccessType.FREE_FOR_ENROLLED:
        return Icons.group;
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
      case AccessType.PAID_FOR_ALL:
        return Icons.attach_money;
    }
  }

  String _getLabel() {
    if (isLocked && price != null) {
      return '$price ج.م';
    }

    switch (accessType) {
      case AccessType.FREE_FOR_ALL:
        return 'مجاني';
      case AccessType.FREE_FOR_ENROLLED:
        return 'للطلاب';
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
      case AccessType.PAID_FOR_ALL:
        return price != null ? '$price ج.م' : 'مدفوع';
    }
  }
}
```

### 9.3 Video Card Widget

```dart
import 'package:flutter/material.dart';
import '../../data/models/video_model.dart';

class VideoCard extends StatelessWidget {
  final VideoModel video;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showActions;

  const VideoCard({
    super.key,
    required this.video,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 80,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // YouTube thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  'https://img.youtube.com/vi/${video.videoId}/mqdefault.jpg',
                  width: 80,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.video_library),
                ),
              ),
              // Play button overlay
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          video.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              video.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            if (video.durationSeconds != null)
              Text(
                _formatDuration(video.durationSeconds!),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
          ],
        ),
        trailing: showActions
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onEdit != null)
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: onEdit,
                    ),
                  if (onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      color: Colors.red,
                      onPressed: onDelete,
                    ),
                ],
              )
            : null,
        onTap: onTap,
      ),
    );
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final minutes = duration.inMinutes;
    final secs = duration.inSeconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}
```

---

## 10. Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isTeacher() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'teacher';
    }
    
    function isStudent() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'student';
    }
    
    function isOwningTeacher(teacherId) {
      return isAuthenticated() && request.auth.uid == teacherId;
    }
    
    function isEnrolledStudent(groupIds) {
      let studentId = request.auth.uid;
      // Check if student is in any of the specified groups
      return exists(/databases/$(database)/documents/teacher_student_links/$(studentId)) &&
             get(/databases/$(database)/documents/teacher_student_links/$(studentId)).data.groupId in groupIds;
    }
    
    function hasUnlockRecord(playlistId) {
      let studentId = request.auth.uid;
      return exists(/databases/$(database)/documents/playlist_unlocks/$(studentId + '_' + playlistId));
    }
    
    // Teachers collection - playlists subcollection
    match /teachers/{teacherId}/playlists/{playlistId} {
      // Teacher can CRUD their own playlists
      allow read, write: if isOwningTeacher(teacherId);
      
      // Students can read based on access type
      allow read: if isStudent() && (
        // FREE_FOR_ALL
        resource.data.accessType == 'FREE_FOR_ALL' ||
        // FREE_FOR_ENROLLED (student is enrolled in selected groups)
        (resource.data.accessType == 'FREE_FOR_ENROLLED' && 
         isEnrolledStudent(resource.data.selectedGroupIds)) ||
        // PAID_FOR_GUESTS_FREE_FOR_ENROLLED (student is enrolled OR has unlock)
        (resource.data.accessType == 'PAID_FOR_GUESTS_FREE_FOR_ENROLLED' && 
         (isEnrolledStudent(resource.data.selectedGroupIds) || hasUnlockRecord(playlistId))) ||
        // PAID_FOR_ALL (student has unlock)
        (resource.data.accessType == 'PAID_FOR_ALL' && hasUnlockRecord(playlistId))
      );
      
      // Videos subcollection
      match /videos/{videoId} {
        // Teacher can CRUD videos in their playlists
        allow read, write: if isOwningTeacher(teacherId);
        
        // Students can read videos if they have access to the playlist
        allow read: if isStudent() && (
          // Check parent playlist access (same logic as above)
          get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.accessType == 'FREE_FOR_ALL' ||
          (get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.accessType == 'FREE_FOR_ENROLLED' && 
           isEnrolledStudent(get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.selectedGroupIds)) ||
          (get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.accessType == 'PAID_FOR_GUESTS_FREE_FOR_ENROLLED' && 
           (isEnrolledStudent(get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.selectedGroupIds) || 
            hasUnlockRecord(playlistId))) ||
          (get(/databases/$(database)/documents/teachers/$(teacherId)/playlists/$(playlistId)).data.accessType == 'PAID_FOR_ALL' && 
           hasUnlockRecord(playlistId))
        );
      }
    }
    
    // Playlist unlocks collection
    match /playlist_unlocks/{unlockId} {
      // Only teachers can create unlock records
      allow create: if isTeacher() && 
                      request.resource.data.teacherId == request.auth.uid &&
                      exists(/databases/$(database)/documents/users/$(request.resource.data.studentId)) &&
                      get(/databases/$(database)/documents/users/$(request.resource.data.studentId)).data.role == 'student';
      
      // Teachers can delete unlock records they created
      allow delete: if isTeacher() && resource.data.teacherId == request.auth.uid;
      
      // Teachers can read unlock records they created
      allow read: if isTeacher() && resource.data.teacherId == request.auth.uid;
      
      // Students can read their own unlock records
      allow read: if isStudent() && resource.data.studentId == request.auth.uid;
    }
  }
}
```

### 10.1 Composite Indexes Required

Create these indexes in Firestore:

```
Collection: teachers/{teacherId}/playlists
Fields:
  - teacherId (Ascending)
  - createdAt (Descending)

Collection: playlist_unlocks
Fields:
  - studentId (Ascending)
  - unlockedAt (Descending)

Collection: playlist_unlocks
Fields:
  - playlistId (Ascending)
  - unlockedAt (Descending)

Collection Group: playlists
Fields:
  - accessType (Ascending)
  - createdAt (Descending)

Collection Group: playlists
Fields:
  - accessType (Ascending)
  - selectedGroupIds (Array)
  - createdAt (Descending)
```

---

## 11. Dependency Injection

### 11.1 Register Dependencies in get_it

Add to `lib/core/di/injection.dart`:

```dart
// Data sources
getIt.registerLazySingleton<PlaylistsRemoteDataSource>(
  () => PlaylistsRemoteDataSourceImpl(
    firestore: getIt<FirebaseFirestore>(),
    uuid: getIt<Uuid>(),
  ),
);

getIt.registerLazySingleton<VideosRemoteDataSource>(
  () => VideosRemoteDataSourceImpl(
    firestore: getIt<FirebaseFirestore>(),
    uuid: getIt<Uuid>(),
  ),
);

getIt.registerLazySingleton<UnlocksRemoteDataSource>(
  () => UnlocksRemoteDataSourceImpl(
    firestore: getIt<FirebaseFirestore>(),
    uuid: getIt<Uuid>(),
  ),
);

// Repositories
getIt.registerLazySingleton<PlaylistsRepository>(
  () => PlaylistsRepositoryImpl(
    remoteDataSource: getIt<PlaylistsRemoteDataSource>(),
  ),
);

getIt.registerLazySingleton<VideosRepository>(
  () => VideosRepositoryImpl(
    remoteDataSource: getIt<VideosRemoteDataSource>(),
  ),
);

getIt.registerLazySingleton<UnlocksRepository>(
  () => UnlocksRepositoryImpl(
    remoteDataSource: getIt<UnlocksRemoteDataSource>(),
  ),
);

// Cubits
getIt.registerFactory<PlaylistsCubit>(
  () => PlaylistsCubit(
    repository: getIt<PlaylistsRepository>(),
  ),
);

getIt.registerFactory<VideosCubit>(
  () => VideosCubit(
    repository: getIt<VideosRepository>(),
  ),
);

getIt.registerFactory<UnlocksCubit>(
  () => UnlocksCubit(
    repository: getIt<UnlocksRepository>(),
  ),
);

// Access Control Service
getIt.registerLazySingleton<AccessControlService>(
  () => AccessControlService(
    playlistsRepository: getIt<PlaylistsRepository>(),
    unlocksRepository: getIt<UnlocksRepository>(),
  ),
);
```

---

## 12. YouTube Integration

### 12.1 Package Configuration

Add to `pubspec.yaml`:

```yaml
dependencies:
  youtube_player_flutter: ^9.0.3
```

### 12.2 Video Player Screen

```dart
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../data/models/video_model.dart';

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;
  final VideoModel? nextVideo;

  const VideoPlayerScreen({
    super.key,
    required this.video,
    this.nextVideo,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.video.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: true,
        showLiveFullscreenButton: true,
      ),
    )..addListener(_onPlayerStateChange);
  }

  void _onPlayerStateChange() {
    if (_controller.value.playerState == PlayerState.ended) {
      if (widget.nextVideo != null) {
        _showNextVideoDialog();
      }
    }
  }

  void _showNextVideoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الفيديو التالي'),
        content: Text('تشغيل: ${widget.nextVideo!.title}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => VideoPlayerScreen(
                    video: widget.nextVideo!,
                    nextVideo: null, // Will be provided by parent
                  ),
                ),
              );
            },
            child: const Text('تشغيل'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.video.title),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          YoutubePlayer(
            controller: _controller,
            showVideoProgressIndicator: true,
            progressIndicatorColor: Colors.red,
            progressColors: const ProgressBarColors(
              playedColor: Colors.red,
              handleColor: Colors.redAccent,
            ),
            onReady: () {
              print('YouTube Player Ready');
            },
            onEnded: (metaData) {
              if (widget.nextVideo != null) {
                _showNextVideoDialog();
              }
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.video.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.video.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.nextVideo != null) ...[
                    const Divider(),
                    const Text(
                      'التالي',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: Container(
                        width: 80,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(
                              'https://img.youtube.com/vi/${widget.nextVideo!.videoId}/mqdefault.jpg',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      title: Text(widget.nextVideo!.title),
                      subtitle: Text(
                        widget.nextVideo!.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => VideoPlayerScreen(
                              video: widget.nextVideo!,
                              nextVideo: null,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

---

## 13. Error Handling

### 13.1 Error Types

```dart
enum PlaylistErrorType {
  NETWORK_ERROR,
  VALIDATION_ERROR,
  PERMISSION_DENIED,
  NOT_FOUND,
  UNKNOWN_ERROR,
}

class PlaylistException implements Exception {
  final String message;
  final PlaylistErrorType type;
  final dynamic originalError;

  PlaylistException({
    required this.message,
    required this.type,
    this.originalError,
  });

  factory PlaylistException.network(String message) {
    return PlaylistException(
      message: message,
      type: PlaylistErrorType.NETWORK_ERROR,
    );
  }

  factory PlaylistException.validation(String message) {
    return PlaylistException(
      message: message,
      type: PlaylistErrorType.VALIDATION_ERROR,
    );
  }

  factory PlaylistException.permissionDenied(String message) {
    return PlaylistException(
      message: message,
      type: PlaylistErrorType.PERMISSION_DENIED,
    );
  }

  factory PlaylistException.notFound(String message) {
    return PlaylistException(
      message: message,
      type: PlaylistErrorType.NOT_FOUND,
    );
  }

  @override
  String toString() => message;
}
```

### 13.2 User-Friendly Error Messages

```dart
class ErrorMessageMapper {
  static String mapErrorToUserMessage(dynamic error) {
    if (error is PlaylistException) {
      switch (error.type) {
        case PlaylistErrorType.NETWORK_ERROR:
          return 'تعذر الاتصال بالإنترنت. يرجى المحاولة مرة أخرى.';
        case PlaylistErrorType.VALIDATION_ERROR:
          return error.message;
        case PlaylistErrorType.PERMISSION_DENIED:
          return 'ليس لديك صلاحية للقيام بهذا الإجراء.';
        case PlaylistErrorType.NOT_FOUND:
          return 'العنصر المطلوب غير موجود.';
        case PlaylistErrorType.UNKNOWN_ERROR:
          return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
      }
    }

    return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
  }
}
```

---

## 14. Validation

### 14.1 Form Validators

```dart
class PlaylistValidators {
  static String? validateTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'العنوان مطلوب';
    }
    if (value.length > 100) {
      return 'العنوان يجب ألا يتجاوز 100 حرف';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    if (value != null && value.length > 500) {
      return 'الوصف يجب ألا يتجاوز 500 حرف';
    }
    return null;
  }

  static String? validatePrice(String? value, AccessType accessType) {
    if (!accessType.requiresPrice) return null;

    if (value == null || value.isEmpty) {
      return 'السعر مطلوب للمحتوى المدفوع';
    }

    final price = double.tryParse(value);
    if (price == null || price <= 0) {
      return 'السعر يجب أن يكون رقماً موجباً';
    }

    return null;
  }

  static String? validateGroups(
    List<String>? selectedGroupIds,
    AccessType accessType,
  ) {
    if (!accessType.requiresGroups) return null;

    if (selectedGroupIds == null || selectedGroupIds.isEmpty) {
      return 'يجب اختيار مجموعة واحدة على الأقل';
    }

    return null;
  }
}

class VideoValidators {
  static String? validateYoutubeUrl(String? value) {
    if (value == null || value.isEmpty) {
      return 'رابط الفيديو مطلوب';
    }

    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/v/([a-zA-Z0-9_-]{11})'),
    ];

    bool isValid = patterns.any((pattern) => pattern.hasMatch(value));

    if (!isValid) {
      return 'رابط يوتيوب غير صحيح';
    }

    return null;
  }

  static String? validateVideoTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'عنوان الفيديو مطلوب';
    }
    if (value.length > 100) {
      return 'العنوان يجب ألا يتجاوز 100 حرف';
    }
    return null;
  }

  static String? validateVideoDescription(String? value) {
    if (value == null || value.isEmpty) {
      return 'وصف الفيديو مطلوب';
    }
    if (value.length > 500) {
      return 'الوصف يجب ألا يتجاوز 500 حرف';
    }
    return null;
  }
}
```

---

## 15. Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property Reflection

After analyzing all 68 acceptance criteria, I identified the following redundancies:
- 1.3 and 9.3 both validate group selection for specific access types → consolidated into Property 2
- 1.4 and 9.4 both validate price for paid access types → consolidated into Property 3
- 2.3 and 9.5 both validate YouTube URL format → consolidated into Property 8
- 7.2 duplicates 2.1 (lazy loading videos) → removed redundancy
- 7.5 duplicates 1.10 (image caching) → removed redundancy
- 7.6 duplicates 3.9 (compound queries) → removed redundancy

The following properties represent the unique, testable behavioral requirements:

### Property 1: Teacher Playlist Filtering

*For any* teacher with playlists, querying playlists by teacherId should return only playlists owned by that teacher and respect pagination boundaries of 20 items per page.

**Validates: Requirements 1.1**

### Property 2: Group Selection Validation

*For any* playlist with access type FREE_FOR_ENROLLED or PAID_FOR_GUESTS_FREE_FOR_ENROLLED, validation should reject submissions where selectedGroupIds is empty or null.

**Validates: Requirements 1.3, 9.3**

### Property 3: Price Validation

*For any* playlist with access type PAID_FOR_ALL or PAID_FOR_GUESTS_FREE_FOR_ENROLLED, validation should reject submissions where price is null, zero, or negative.

**Validates: Requirements 1.4, 9.4**

### Property 4: Firestore Path Structure

*For any* valid playlist created by a teacher, the document should exist at the path teachers/{teacherId}/playlists/{playlistId} in Firestore.

**Validates: Requirements 1.5**

### Property 5: Playlist Field Updates

*For any* existing playlist, applying updates to allowed fields (title, description, accessType, selectedGroupIds, price) should persist those changes and be retrievable in subsequent reads.

**Validates: Requirements 1.6**

### Property 6: Cascade Deletion

*For any* playlist with videos, deleting the playlist should remove both the playlist document and all video documents in the videos subcollection.

**Validates: Requirements 1.8**

### Property 7: Thumbnail Round-Trip

*For any* playlist with a thumbnailUrl value, saving and retrieving the playlist should preserve the thumbnailUrl field correctly.

**Validates: Requirements 1.9**

### Property 8: YouTube URL Validation and Extraction

*For any* valid YouTube URL in formats (watch?v=, youtu.be/, embed/, v/), the system should extract the 11-character video ID correctly, and reject invalid URLs.

**Validates: Requirements 2.3, 2.4, 9.5**

### Property 9: Video Order Preservation

*For any* reordering operation on playlist videos, the orderIndex values should be updated such that the new sequence is maintained when videos are retrieved in orderIndex order.

**Validates: Requirements 2.5**

### Property 10: Selective Video Deletion

*For any* video in a playlist with multiple videos, deleting that video should remove only the target video while preserving all other videos in the playlist.

**Validates: Requirements 2.6**

### Property 11: Timestamp Generation

*For any* video creation or update operation, the system should set createdAt timestamp on creation and update the updatedAt timestamp on modifications.

**Validates: Requirements 2.9**

### Property 12: FREE_FOR_ALL Access

*For any* student querying accessible playlists, all playlists with accessType FREE_FOR_ALL should be included in the results regardless of the student's enrollment status.

**Validates: Requirements 3.1**

### Property 13: Enrollment-Based Access

*For any* student who is a member of groups [G1, G2, ...], querying accessible playlists should include all playlists with accessType FREE_FOR_ENROLLED where selectedGroupIds contains any of [G1, G2, ...].

**Validates: Requirements 3.2, 3.3**

### Property 14: Unlock-Based Access

*For any* student with unlock records for playlists [P1, P2, ...], querying accessible playlists should include those playlists regardless of their access type or the student's enrollment status.

**Validates: Requirements 3.4**

### Property 15: Access Display Logic

*For any* paid playlist, if an unlock record exists for a student, the system should display an unlocked indicator; otherwise, it should display a locked indicator with price information.

**Validates: Requirements 3.5, 3.6**

### Property 16: Access Prevention

*For any* locked playlist (no unlock record and not in enrolled groups), a student attempting to open it should be prevented from accessing videos and shown payment instructions.

**Validates: Requirements 3.8**

### Property 17: Unlock Record Creation

*For any* unlock operation confirmed by a teacher, the system should create a document in playlist_unlocks collection containing all required fields: unlockId, teacherId, playlistId, studentId, unlockedAt, paymentMethod, and notes.

**Validates: Requirements 4.5**

### Property 18: Immediate Access Grant

*For any* unlock record created for (studentId, playlistId), the student's accessible playlists query should immediately include that playlist.

**Validates: Requirements 4.6**

### Property 19: Immediate Access Revocation

*For any* unlock record deletion for (studentId, playlistId), the student's accessible playlists query should immediately exclude that playlist (unless other access rules apply).

**Validates: Requirements 4.9**

### Property 20: Next Video Navigation

*For any* video that is not the last in a playlist's ordered sequence, the video player should provide navigation to the next video based on orderIndex.

**Validates: Requirements 5.3**

### Property 21: Error Message Display

*For any* network error or invalid YouTube URL during video loading, the system should display an appropriate error message to the user.

**Validates: Requirements 5.5, 5.6**

### Property 22: Playlist Position Tracking

*For any* sequence of video navigation operations within a playlist, the system should maintain the current position so the user can resume from where they left off.

**Validates: Requirements 5.8**

### Property 23: Authentication State Preservation

*For any* navigation operation within the playlists feature, the teacher's or student's authentication state should remain valid and accessible.

**Validates: Requirements 6.6**

### Property 24: Pagination Cursor Management

*For any* paginated playlist or video query, loading the next page should use the last DocumentSnapshot from the previous page as the cursor and return the correct next set of items.

**Validates: Requirements 7.1, 7.3**

### Property 25: Batch Write Operations

*For any* playlist deletion with multiple videos, the system should use batch write operations to delete all documents atomically.

**Validates: Requirements 7.7**

### Property 26: Cache Staleness Indication

*For any* network error when cached data exists, the system should display the cached data along with a staleness indicator to inform the user.

**Validates: Requirements 7.9**

### Property 27: Serialization Round-Trip

*For any* data model instance (Playlist, Video, UnlockRecord), converting to Firestore format via toFirestore() and back via fromFirestore() should produce an equivalent object with all fields preserved.

**Validates: Requirements 8.5**

### Property 28: Repository Error Conversion

*For any* error thrown by the RemoteDataSource layer, the Repository should catch it and convert it to a domain-level exception with an appropriate error type.

**Validates: Requirements 8.8**

### Property 29: Title Length Validation

*For any* playlist title string, validation should accept titles with length 1-100 characters and reject empty strings or strings exceeding 100 characters.

**Validates: Requirements 9.1**

### Property 30: Description Length Validation

*For any* playlist or video description string, validation should accept descriptions up to 500 characters and reject strings exceeding 500 characters.

**Validates: Requirements 9.2**

### Property 31: Error Message User-Friendliness

*For any* Firestore write failure, the system should display a user-friendly error message (in Arabic) rather than exposing technical error details.

**Validates: Requirements 9.6**

### Property 32: Offline Write Prevention

*For any* write operation attempted when network is unavailable, the system should prevent the operation and display an offline indicator.

**Validates: Requirements 9.7**

### Property 33: Validation Feedback

*For any* form validation failure, the system should highlight the invalid field and display an inline error message.

**Validates: Requirements 9.8**

### Property 34: Sensitive Data Exclusion from Logs

*For any* error logged to console, the log message should not contain sensitive data fields (passwords, tokens, personal information).

**Validates: Requirements 9.9**

---

## 16. Testing Strategy

### 16.1 Unit Testing

**Focus Areas:**
- Data model serialization (toFirestore/fromFirestore round-trips)
- Validation logic (form validators)
- Access control decision algorithm
- YouTube video ID extraction
- Error message mapping

**Example Test:**

```dart
test('YouTube video ID extraction from various URL formats', () {
  final dataSource = VideosRemoteDataSourceImpl(
    firestore: mockFirestore,
    uuid: mockUuid,
  );

  expect(
    dataSource.extractYoutubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
    equals('dQw4w9WgXcQ'),
  );

  expect(
    dataSource.extractYoutubeVideoId('https://youtu.be/dQw4w9WgXcQ'),
    equals('dQw4w9WgXcQ'),
  );

  expect(
    dataSource.extractYoutubeVideoId('https://www.youtube.com/embed/dQw4w9WgXcQ'),
    equals('dQw4w9WgXcQ'),
  );

  expect(
    () => dataSource.extractYoutubeVideoId('https://invalid.com/video'),
    throwsException,
  );
});
```

### 16.2 Property-Based Testing

**Recommended Properties for PBT:**

1. **Property 1 (Teacher Playlist Filtering)** - Generate teachers with 0-100 playlists, verify filtering and pagination
2. **Property 2 & 3 (Validation)** - Generate random access types and field combinations, verify validation rules
3. **Property 5 (Field Updates)** - Generate random update combinations, verify persistence
4. **Property 8 (YouTube URL Extraction)** - Generate valid/invalid YouTube URLs, verify extraction/rejection
5. **Property 27 (Serialization Round-Trip)** - Generate random model instances, verify toFirestore/fromFirestore equivalence

**Configuration:**
- Minimum 100 iterations per property test
- Each test references its design property number

### 16.3 Integration Testing

**Focus Areas (1-3 examples each):**
- Firestore security rules validation (use Firestore emulator)
- YouTube player integration
- Navigation flows
- Image caching behavior
- Offline/online state transitions
- UI element presence (tabs, dialogs, buttons)

**Example Integration Test:**

```dart
testWidgets('Teacher can create playlist and it appears in list', (tester) async {
  // Arrange: Mock teacher authenticated
  when(mockAuthCubit.state).thenReturn(
    AuthAuthenticated(teacherUser),
  );

  // Act: Navigate to playlists screen and create playlist
  await tester.pumpWidget(createApp());
  await tester.tap(find.byIcon(Icons.video_library));
  await tester.pumpAndSettle();
  
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();
  
  await tester.enterText(find.byKey(Key('titleField')), 'Test Playlist');
  await tester.enterText(find.byKey(Key('descriptionField')), 'Description');
  await tester.tap(find.text('حفظ'));
  await tester.pumpAndSettle();

  // Assert: Playlist appears in list
  expect(find.text('Test Playlist'), findsOneWidget);
});
```

---

## 17. Performance Considerations

### 17.1 Pagination Strategy

- Use DocumentSnapshot cursors for stateless pagination
- Limit queries to 20 items per page
- Maintain cursor in Cubit state for "load more" functionality
- Pre-fetch next page when user scrolls to 90% of current list

### 17.2 Caching Strategy

**Playlist Metadata:**
- Cache in memory during session (Cubit state)
- Invalidate on create/update/delete operations
- Display cached data with staleness indicator on network errors

**Thumbnail Images:**
- Use Flutter's default image caching (`Image.network`)
- Set `cacheWidth` and `cacheHeight` for memory optimization
- Implement placeholder while loading

**Video Thumbnails:**
- Use YouTube's thumbnail API: `https://img.youtube.com/vi/{videoId}/mqdefault.jpg`
- Cached automatically by Flutter

### 17.3 Firestore Read Optimization

- Lazy-load videos only when playlist is opened (don't load on list view)
- Use `limit()` on all queries to prevent over-fetching
- Implement optimistic UI updates to reduce perceived latency
- Batch write operations for multi-document changes (playlist deletion)

### 17.4 Query Optimization

```dart
// ✅ Good: Compound query with index
firestore
  .collectionGroup('playlists')
  .where('accessType', isEqualTo: 'FREE_FOR_ENROLLED')
  .where('selectedGroupIds', arrayContainsAny: enrolledGroupIds)
  .get()

// ❌ Bad: Multiple separate queries
for (final groupId in enrolledGroupIds) {
  await firestore
    .collectionGroup('playlists')
    .where('accessType', isEqualTo: 'FREE_FOR_ENROLLED')
    .where('selectedGroupIds', arrayContains: groupId)
    .get()
}
```

---

## 18. Accessibility

### 18.1 Arabic Language Support

- All UI text in Arabic (RTL direction)
- Use Arabic numerals for prices and counts
- Proper RTL layout for ListTiles and Cards
- Arabic error messages

### 18.2 Screen Reader Support

- Semantic labels for all interactive elements
- Announce state changes (loading, success, error)
- Descriptive button labels

---

## 19. Summary

This design document provides a complete technical specification for the Teacher Video Playlists System following Clean Architecture principles with:

- **3 Data Models**: PlaylistModel, VideoModel, UnlockRecordModel
- **3 State Management Cubits**: PlaylistsCubit, VideosCubit, UnlocksCubit
- **3 Remote Data Sources**: Playlists, Videos, Unlocks
- **3 Repository Implementations**: Full CRUD operations
- **Access Control Algorithm**: 4-level decision tree
- **Firestore Security Rules**: Comprehensive role-based access
- **6 UI Components**: Screens and widgets for teacher and student views
- **YouTube Integration**: Video playback with next video navigation
- **Pagination**: Cursor-based with 20 items per page
- **Validation**: Form validators for all input fields
- **Error Handling**: User-friendly messages and retry mechanisms
- **34 Correctness Properties**: Testable specifications for all functional requirements

The implementation follows existing project patterns from the Groups feature and integrates seamlessly with the current Teacher Dashboard navigation structure.
