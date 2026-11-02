import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum AttendanceStatus { present, absent, late, excused }

class AttendanceRecordModel extends Equatable {
  final String id;
  final String sessionId;
  final String teacherId;
  final String teacherName;
  final String studentId;
  final String studentName;
  final String studentCode;
  final String groupId;
  final String groupName;
  final String subject;
  final AttendanceStatus status;
  final DateTime markedAt;
  final String? markedBy;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AttendanceRecordModel({
    required this.id,
    required this.sessionId,
    required this.teacherId,
    required this.teacherName,
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.groupId,
    required this.groupName,
    required this.subject,
    required this.status,
    required this.markedAt,
    this.markedBy,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPresent => status == AttendanceStatus.present;
  bool get isAbsent => status == AttendanceStatus.absent;
  bool get isLate => status == AttendanceStatus.late;
  bool get isExcused => status == AttendanceStatus.excused;

  factory AttendanceRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AttendanceRecordModel(
      id: doc.id,
      sessionId: data['sessionId'] as String,
      teacherId: data['teacherId'] as String,
      teacherName: data['teacherName'] as String? ?? 'غير معروف',
      studentId: data['studentId'] as String,
      studentName: data['studentName'] as String,
      studentCode: data['studentCode'] as String,
      groupId: data['groupId'] as String,
      groupName: data['groupName'] as String? ?? 'غير معروف',
      subject: data['subject'] as String? ?? '',
      status: _statusFromString(data['status'] as String),
      markedAt: (data['markedAt'] as Timestamp).toDate(),
      markedBy: data['markedBy'] as String?,
      notes: data['notes'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'sessionId': sessionId,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'studentId': studentId,
      'studentName': studentName,
      'studentCode': studentCode,
      'groupId': groupId,
      'groupName': groupName,
      'subject': subject,
      'status': status.name,
      'markedAt': Timestamp.fromDate(markedAt),
      'markedBy': markedBy,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static AttendanceStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return AttendanceStatus.present;
      case 'absent':
        return AttendanceStatus.absent;
      case 'late':
        return AttendanceStatus.late;
      case 'excused':
        return AttendanceStatus.excused;
      default:
        return AttendanceStatus.absent;
    }
  }

  AttendanceRecordModel copyWith({
    String? id,
    String? sessionId,
    String? teacherId,
    String? teacherName,
    String? studentId,
    String? studentName,
    String? studentCode,
    String? groupId,
    String? groupName,
    String? subject,
    AttendanceStatus? status,
    DateTime? markedAt,
    String? markedBy,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceRecordModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentCode: studentCode ?? this.studentCode,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      subject: subject ?? this.subject,
      status: status ?? this.status,
      markedAt: markedAt ?? this.markedAt,
      markedBy: markedBy ?? this.markedBy,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        sessionId,
        studentId,
        status,
        markedAt,
        updatedAt,
      ];
}
