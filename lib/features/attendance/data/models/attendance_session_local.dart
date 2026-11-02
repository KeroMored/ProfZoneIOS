import 'package:equatable/equatable.dart';

class AttendanceSessionLocal extends Equatable {
  final int? id;
  final String sessionId;
  final String groupId;
  final String groupName;
  final String teacherId;
  final DateTime sessionDate;
  final String sessionTime;
  final bool isSynced;
  final DateTime createdAt;
  final DateTime? syncedAt;

  const AttendanceSessionLocal({
    this.id,
    required this.sessionId,
    required this.groupId,
    required this.groupName,
    required this.teacherId,
    required this.sessionDate,
    required this.sessionTime,
    this.isSynced = false,
    required this.createdAt,
    this.syncedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sessionId': sessionId,
      'groupId': groupId,
      'groupName': groupName,
      'teacherId': teacherId,
      'sessionDate': sessionDate.toIso8601String(),
      'sessionTime': sessionTime,
      'isSynced': isSynced ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'syncedAt': syncedAt?.toIso8601String(),
    };
  }

  factory AttendanceSessionLocal.fromMap(Map<String, dynamic> map) {
    return AttendanceSessionLocal(
      id: map['id'] as int?,
      sessionId: map['sessionId'] as String,
      groupId: map['groupId'] as String,
      groupName: map['groupName'] as String,
      teacherId: map['teacherId'] as String,
      sessionDate: DateTime.parse(map['sessionDate'] as String),
      sessionTime: map['sessionTime'] as String,
      isSynced: (map['isSynced'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      syncedAt: map['syncedAt'] != null
          ? DateTime.parse(map['syncedAt'] as String)
          : null,
    );
  }

  AttendanceSessionLocal copyWith({
    int? id,
    String? sessionId,
    String? groupId,
    String? groupName,
    String? teacherId,
    DateTime? sessionDate,
    String? sessionTime,
    bool? isSynced,
    DateTime? createdAt,
    DateTime? syncedAt,
  }) {
    return AttendanceSessionLocal(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      teacherId: teacherId ?? this.teacherId,
      sessionDate: sessionDate ?? this.sessionDate,
      sessionTime: sessionTime ?? this.sessionTime,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        sessionId,
        groupId,
        groupName,
        teacherId,
        sessionDate,
        sessionTime,
        isSynced,
        createdAt,
        syncedAt,
      ];
}
