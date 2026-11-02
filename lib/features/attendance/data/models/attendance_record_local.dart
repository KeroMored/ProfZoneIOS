import 'package:equatable/equatable.dart';

class AttendanceRecordLocal extends Equatable {
  final String recordId;
  final String sessionId;
  final String studentId;
  final String studentName;
  final String studentCode;
  final DateTime scannedAt;
  final bool isSynced;

  const AttendanceRecordLocal({
    required this.recordId,
    required this.sessionId,
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.scannedAt,
    this.isSynced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'recordId': recordId,
      'sessionId': sessionId,
      'studentId': studentId,
      'studentName': studentName,
      'studentCode': studentCode,
      'scannedAt': scannedAt.toIso8601String(),
      'isSynced': isSynced ? 1 : 0,
    };
  }

  factory AttendanceRecordLocal.fromMap(Map<String, dynamic> map) {
    return AttendanceRecordLocal(
      recordId: map['recordId'] as String,
      sessionId: map['sessionId'] as String,
      studentId: map['studentId'] as String,
      studentName: map['studentName'] as String,
      studentCode: map['studentCode'] as String,
      scannedAt: DateTime.parse(map['scannedAt'] as String),
      isSynced: (map['isSynced'] as int) == 1,
    );
  }

  AttendanceRecordLocal copyWith({
    String? recordId,
    String? sessionId,
    String? studentId,
    String? studentName,
    String? studentCode,
    DateTime? scannedAt,
    bool? isSynced,
  }) {
    return AttendanceRecordLocal(
      recordId: recordId ?? this.recordId,
      sessionId: sessionId ?? this.sessionId,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentCode: studentCode ?? this.studentCode,
      scannedAt: scannedAt ?? this.scannedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  @override
  List<Object?> get props => [
        recordId,
        sessionId,
        studentId,
        studentName,
        studentCode,
        scannedAt,
        isSynced,
      ];
}
