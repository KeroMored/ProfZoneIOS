import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'access_type.dart';

/// Playlist Model
/// Represents a collection of videos with metadata, access control settings, and pricing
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
