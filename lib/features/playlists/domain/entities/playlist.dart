import 'package:equatable/equatable.dart';
import '../../data/models/access_type.dart';

/// Playlist Entity
/// Domain representation of a playlist - a collection of videos with metadata,
/// access control settings, and pricing information.
/// This is the business logic representation, independent of data sources.
class Playlist extends Equatable {
  /// Unique identifier for the playlist
  final String id;

  /// ID of the teacher who owns this playlist
  final String teacherId;

  /// Display title of the playlist
  final String title;

  /// Detailed description of the playlist content
  final String description;

  /// Access control type determining who can view this playlist
  final AccessType accessType;

  /// List of group IDs that have access (for enrollment-based access types)
  final List<String> selectedGroupIds;

  /// Price in the local currency (required for paid access types)
  final double? price;

  /// URL to the playlist thumbnail image
  final String? thumbnailUrl;

  /// Number of videos in this playlist
  final int videoCount;

  /// Timestamp when the playlist was created
  final DateTime createdAt;

  /// Timestamp when the playlist was last updated
  final DateTime updatedAt;

  const Playlist({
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

  /// Creates a copy of this playlist with the given fields replaced
  Playlist copyWith({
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
    return Playlist(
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

  /// Checks if this playlist is free for all users
  bool get isFreeForAll => accessType == AccessType.FREE_FOR_ALL;

  /// Checks if this playlist requires enrollment
  bool get requiresEnrollment =>
      accessType == AccessType.FREE_FOR_ENROLLED ||
      accessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED;

  /// Checks if this playlist has paid access
  bool get isPaid => accessType.isPaid;

  /// Checks if this playlist requires a price to be set
  bool get requiresPrice => accessType.requiresPrice;

  /// Checks if this playlist requires group selection
  bool get requiresGroups => accessType.requiresGroups;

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

  @override
  bool get stringify => true;
}
