import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum LiveStatus {
  scheduled,
  live,
  ended,
}

class LiveSessionModel extends Equatable {
  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final String? description;
  final DateTime? scheduledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final LiveStatus status;
  final String roomName;
  final List<String> groupIds; // Groups allowed to join this live
  final List<String> raisedHands;
  final Map<String, bool> micPermissions;
  final int viewerCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LiveSessionModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    this.description,
    this.scheduledAt,
    this.startedAt,
    this.endedAt,
    required this.status,
    required this.roomName,
    this.groupIds = const [],
    this.raisedHands = const [],
    this.micPermissions = const {},
    this.viewerCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LiveSessionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return LiveSessionModel(
      id: doc.id,
      teacherId: data['teacherId'] ?? '',
      teacherName: data['teacherName'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      scheduledAt: data['scheduledAt'] != null
          ? (data['scheduledAt'] as Timestamp).toDate()
          : null,
      startedAt: data['startedAt'] != null
          ? (data['startedAt'] as Timestamp).toDate()
          : null,
      endedAt: data['endedAt'] != null
          ? (data['endedAt'] as Timestamp).toDate()
          : null,
      status: _statusFromString(data['status'] ?? 'scheduled'),
      roomName: data['roomName'] ?? doc.id,
      groupIds: List<String>.from(data['groupIds'] ?? []),
      raisedHands: List<String>.from(data['raisedHands'] ?? []),
      micPermissions: Map<String, bool>.from(data['micPermissions'] ?? {}),
      viewerCount: data['viewerCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'description': description,
      'scheduledAt': scheduledAt != null
          ? Timestamp.fromDate(scheduledAt!)
          : null,
      'startedAt': startedAt != null
          ? Timestamp.fromDate(startedAt!)
          : null,
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'status': status.name,
      'roomName': roomName,
      'groupIds': groupIds,
      'raisedHands': raisedHands,
      'micPermissions': micPermissions,
      'viewerCount': viewerCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static LiveStatus _statusFromString(String status) {
    switch (status) {
      case 'scheduled':
        return LiveStatus.scheduled;
      case 'live':
        return LiveStatus.live;
      case 'ended':
        return LiveStatus.ended;
      default:
        return LiveStatus.scheduled;
    }
  }

  LiveSessionModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    String? title,
    String? description,
    DateTime? scheduledAt,
    DateTime? startedAt,
    DateTime? endedAt,
    LiveStatus? status,
    String? roomName,
    List<String>? groupIds,
    List<String>? raisedHands,
    Map<String, bool>? micPermissions,
    int? viewerCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LiveSessionModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      status: status ?? this.status,
      roomName: roomName ?? this.roomName,
      groupIds: groupIds ?? this.groupIds,
      raisedHands: raisedHands ?? this.raisedHands,
      micPermissions: micPermissions ?? this.micPermissions,
      viewerCount: viewerCount ?? this.viewerCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        teacherName,
        title,
        description,
        scheduledAt,
        startedAt,
        endedAt,
        status,
        roomName,
        groupIds,
        raisedHands,
        micPermissions,
        viewerCount,
        createdAt,
        updatedAt,
      ];
}
