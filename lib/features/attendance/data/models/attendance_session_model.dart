import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum SessionStatus { active, completed, cancelled }

class AttendanceSessionModel extends Equatable {
  final String id;
  final String teacherId;
  final String teacherName;
  final String groupId;
  final String groupName;
  final String subject;
  final DateTime sessionDate;
  final DateTime startTime;
  final DateTime? endTime;
  final SessionStatus status;
  final int totalStudents;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int excusedCount;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AttendanceSessionModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.groupId,
    required this.groupName,
    required this.subject,
    required this.sessionDate,
    required this.startTime,
    this.endTime,
    this.status = SessionStatus.active,
    this.totalStudents = 0,
    this.presentCount = 0,
    this.absentCount = 0,
    this.lateCount = 0,
    this.excusedCount = 0,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == SessionStatus.active;
  bool get isCompleted => status == SessionStatus.completed;
  
  double get attendanceRate {
    if (totalStudents == 0) return 0.0;
    return (presentCount / totalStudents) * 100;
  }

  factory AttendanceSessionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AttendanceSessionModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      teacherName: data['teacherName'] as String? ?? 'غير معروف',
      groupId: data['groupId'] as String,
      groupName: data['groupName'] as String,
      subject: data['subject'] as String,
      sessionDate: (data['sessionDate'] as Timestamp).toDate(),
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      status: _statusFromString(data['status'] as String),
      totalStudents: data['totalStudents'] as int? ?? 0,
      presentCount: data['presentCount'] as int? ?? 0,
      absentCount: data['absentCount'] as int? ?? 0,
      lateCount: data['lateCount'] as int? ?? 0,
      excusedCount: data['excusedCount'] as int? ?? 0,
      notes: data['notes'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'teacherName': teacherName,
      'groupId': groupId,
      'groupName': groupName,
      'subject': subject,
      'sessionDate': Timestamp.fromDate(sessionDate),
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'status': status.name,
      'totalStudents': totalStudents,
      'presentCount': presentCount,
      'absentCount': absentCount,
      'lateCount': lateCount,
      'excusedCount': excusedCount,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static SessionStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return SessionStatus.active;
      case 'completed':
        return SessionStatus.completed;
      case 'cancelled':
        return SessionStatus.cancelled;
      default:
        return SessionStatus.active;
    }
  }

  AttendanceSessionModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    String? groupId,
    String? groupName,
    String? subject,
    DateTime? sessionDate,
    DateTime? startTime,
    DateTime? endTime,
    SessionStatus? status,
    int? totalStudents,
    int? presentCount,
    int? absentCount,
    int? lateCount,
    int? excusedCount,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceSessionModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      subject: subject ?? this.subject,
      sessionDate: sessionDate ?? this.sessionDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      totalStudents: totalStudents ?? this.totalStudents,
      presentCount: presentCount ?? this.presentCount,
      absentCount: absentCount ?? this.absentCount,
      lateCount: lateCount ?? this.lateCount,
      excusedCount: excusedCount ?? this.excusedCount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        groupId,
        sessionDate,
        startTime,
        endTime,
        status,
        totalStudents,
        presentCount,
        absentCount,
        lateCount,
        excusedCount,
        updatedAt,
      ];
}
