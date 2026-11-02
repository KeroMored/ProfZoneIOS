import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/attendance_session_model.dart';
import '../models/attendance_record_model.dart';

// Convert AttendanceSessionModel to Database Entry
AttendanceSessionsCompanion sessionModelToCompanion(AttendanceSessionModel model) {
  return AttendanceSessionsCompanion(
    sessionId: Value(model.id),
    teacherId: Value(model.teacherId),
    teacherName: Value(model.teacherName),
    groupId: Value(model.groupId),
    groupName: Value(model.groupName),
    subject: Value(model.subject),
    sessionDate: Value(model.sessionDate),
    startTime: Value(model.startTime),
    endTime: Value(model.endTime),
    status: Value(model.status.name),
    totalStudents: Value(model.totalStudents),
    presentCount: Value(model.presentCount),
    absentCount: Value(model.absentCount),
    lateCount: Value(model.lateCount),
    excusedCount: Value(model.excusedCount),
    notes: Value(model.notes),
    isSynced: const Value(false),
    createdAt: Value(model.createdAt),
    updatedAt: Value(model.updatedAt),
  );
}

// Convert Database Entry to AttendanceSessionModel
AttendanceSessionModel sessionFromDb(AttendanceSession dbSession) {
  return AttendanceSessionModel(
    id: dbSession.sessionId,
    teacherId: dbSession.teacherId,
    teacherName: dbSession.teacherName,
    groupId: dbSession.groupId,
    groupName: dbSession.groupName,
    subject: dbSession.subject,
    sessionDate: dbSession.sessionDate,
    startTime: dbSession.startTime,
    endTime: dbSession.endTime,
    status: _sessionStatusFromString(dbSession.status),
    totalStudents: dbSession.totalStudents,
    presentCount: dbSession.presentCount,
    absentCount: dbSession.absentCount,
    lateCount: dbSession.lateCount,
    excusedCount: dbSession.excusedCount,
    notes: dbSession.notes,
    createdAt: dbSession.createdAt,
    updatedAt: dbSession.updatedAt,
  );
}

SessionStatus _sessionStatusFromString(String status) {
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

// Convert AttendanceRecordModel to Database Entry
AttendanceRecordsCompanion recordModelToCompanion(AttendanceRecordModel model) {
  return AttendanceRecordsCompanion(
    recordId: Value(model.id),
    sessionId: Value(model.sessionId),
    teacherId: Value(model.teacherId),
    teacherName: Value(model.teacherName),
    studentId: Value(model.studentId),
    studentName: Value(model.studentName),
    studentCode: Value(model.studentCode),
    groupId: Value(model.groupId),
    groupName: Value(model.groupName),
    subject: Value(model.subject),
    status: Value(model.status.name),
    markedAt: Value(model.markedAt),
    markedBy: Value(model.markedBy),
    notes: Value(model.notes),
    isSynced: const Value(false),
    createdAt: Value(model.createdAt),
    updatedAt: Value(model.updatedAt),
  );
}

// Convert Database Entry to AttendanceRecordModel
AttendanceRecordModel recordFromDb(AttendanceRecord dbRecord) {
  return AttendanceRecordModel(
    id: dbRecord.recordId,
    sessionId: dbRecord.sessionId,
    teacherId: dbRecord.teacherId,
    teacherName: dbRecord.teacherName,
    studentId: dbRecord.studentId,
    studentName: dbRecord.studentName,
    studentCode: dbRecord.studentCode,
    groupId: dbRecord.groupId,
    groupName: dbRecord.groupName,
    subject: dbRecord.subject,
    status: _attendanceStatusFromString(dbRecord.status),
    markedAt: dbRecord.markedAt,
    markedBy: dbRecord.markedBy,
    notes: dbRecord.notes,
    createdAt: dbRecord.createdAt,
    updatedAt: dbRecord.updatedAt,
  );
}

AttendanceStatus _attendanceStatusFromString(String status) {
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
