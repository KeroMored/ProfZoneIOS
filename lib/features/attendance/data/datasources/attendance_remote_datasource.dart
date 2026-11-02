import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/attendance_record_model.dart';
import '../models/attendance_session_model.dart';

abstract class AttendanceRemoteDataSource {
  // Sessions
  Future<AttendanceSessionModel> createSession(AttendanceSessionModel session);
  Future<void> updateSession(AttendanceSessionModel session);
  Future<AttendanceSessionModel?> getSession(String sessionId);
  Future<List<AttendanceSessionModel>> getSessions({
    required String teacherId,
    String? groupId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
  });
  Future<void> completeSession(String sessionId);
  Future<void> deleteSession(String sessionId);

  // Records
  Future<AttendanceRecordModel> createRecord(AttendanceRecordModel record);
  Future<void> updateRecord(AttendanceRecordModel record);
  Future<List<AttendanceRecordModel>> getSessionRecords(String sessionId);
  Future<AttendanceRecordModel?> getStudentRecord({
    required String sessionId,
    required String studentId,
  });
  Future<void> deleteRecord(String recordId);

  // Statistics
  Future<Map<String, dynamic>> getStudentAttendanceStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Map<String, dynamic>> getGroupAttendanceStats({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  });
}

class AttendanceRemoteDataSourceImpl implements AttendanceRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  AttendanceRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  // ============ SESSIONS ============

  @override
  Future<AttendanceSessionModel> createSession(
    AttendanceSessionModel session,
  ) async {
    try {
      final docRef = firestore.collection('attendance_sessions').doc(session.id);
      await docRef.set(session.toFirestore());
      
      final doc = await docRef.get();
      return AttendanceSessionModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateSession(AttendanceSessionModel session) async {
    try {
      await firestore
          .collection('attendance_sessions')
          .doc(session.id)
          .update(session.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AttendanceSessionModel?> getSession(String sessionId) async {
    try {
      final doc = await firestore
          .collection('attendance_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) return null;

      return AttendanceSessionModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<AttendanceSessionModel>> getSessions({
    required String teacherId,
    String? groupId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
  }) async {
    try {
      Query query = firestore
          .collection('attendance_sessions')
          .where('teacherId', isEqualTo: teacherId);

      if (groupId != null) {
        query = query.where('groupId', isEqualTo: groupId);
      }

      if (startDate != null) {
        query = query.where(
          'sessionDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'sessionDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      query = query.orderBy('sessionDate', descending: true).limit(limit);

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => AttendanceSessionModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> completeSession(String sessionId) async {
    try {
      await firestore.collection('attendance_sessions').doc(sessionId).update({
        'status': SessionStatus.completed.name,
        'endTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    try {
      // Delete session
      await firestore.collection('attendance_sessions').doc(sessionId).delete();

      // Delete all records for this session
      final records = await firestore
          .collection('attendance_records')
          .where('sessionId', isEqualTo: sessionId)
          .get();

      final batch = firestore.batch();
      for (final doc in records.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }

  // ============ RECORDS ============

  @override
  Future<AttendanceRecordModel> createRecord(
    AttendanceRecordModel record,
  ) async {
    try {
      final docRef = firestore.collection('attendance_records').doc(record.id);
      await docRef.set(record.toFirestore());

      // Update session counts
      await _updateSessionCounts(record.sessionId);

      final doc = await docRef.get();
      return AttendanceRecordModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateRecord(AttendanceRecordModel record) async {
    try {
      await firestore
          .collection('attendance_records')
          .doc(record.id)
          .update(record.toFirestore());

      // Update session counts
      await _updateSessionCounts(record.sessionId);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<AttendanceRecordModel>> getSessionRecords(
    String sessionId,
  ) async {
    try {
      final snapshot = await firestore
          .collection('attendance_records')
          .where('sessionId', isEqualTo: sessionId)
          .orderBy('markedAt')
          .get();

      return snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AttendanceRecordModel?> getStudentRecord({
    required String sessionId,
    required String studentId,
  }) async {
    try {
      final snapshot = await firestore
          .collection('attendance_records')
          .where('sessionId', isEqualTo: sessionId)
          .where('studentId', isEqualTo: studentId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return AttendanceRecordModel.fromFirestore(snapshot.docs.first);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deleteRecord(String recordId) async {
    try {
      // Get record to update session counts
      final doc = await firestore
          .collection('attendance_records')
          .doc(recordId)
          .get();

      if (doc.exists) {
        final record = AttendanceRecordModel.fromFirestore(doc);
        await doc.reference.delete();
        
        // Update session counts
        await _updateSessionCounts(record.sessionId);
      }
    } catch (e) {
      rethrow;
    }
  }

  // ============ STATISTICS ============

  @override
  Future<Map<String, dynamic>> getStudentAttendanceStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = firestore
          .collection('attendance_records')
          .where('teacherId', isEqualTo: teacherId)
          .where('studentId', isEqualTo: studentId);

      if (startDate != null) {
        query = query.where(
          'markedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'markedAt',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.get();

      int totalSessions = snapshot.docs.length;
      int presentCount = 0;
      int absentCount = 0;
      int lateCount = 0;
      int excusedCount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final status = data['status'] as String;

        switch (status.toLowerCase()) {
          case 'present':
            presentCount++;
            break;
          case 'absent':
            absentCount++;
            break;
          case 'late':
            lateCount++;
            break;
          case 'excused':
            excusedCount++;
            break;
        }
      }

      final attendanceRate = totalSessions > 0
          ? ((presentCount + lateCount) / totalSessions) * 100
          : 0.0;

      return {
        'totalSessions': totalSessions,
        'presentCount': presentCount,
        'absentCount': absentCount,
        'lateCount': lateCount,
        'excusedCount': excusedCount,
        'attendanceRate': attendanceRate,
      };
    } catch (e) {
      return {
        'totalSessions': 0,
        'presentCount': 0,
        'absentCount': 0,
        'lateCount': 0,
        'excusedCount': 0,
        'attendanceRate': 0.0,
      };
    }
  }

  @override
  Future<Map<String, dynamic>> getGroupAttendanceStats({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = firestore
          .collection('attendance_sessions')
          .where('groupId', isEqualTo: groupId);

      if (startDate != null) {
        query = query.where(
          'sessionDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'sessionDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.get();

      int totalSessions = snapshot.docs.length;
      int totalPresent = 0;
      int totalAbsent = 0;
      int totalLate = 0;
      int totalExcused = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalPresent += (data['presentCount'] as int? ?? 0);
        totalAbsent += (data['absentCount'] as int? ?? 0);
        totalLate += (data['lateCount'] as int? ?? 0);
        totalExcused += (data['excusedCount'] as int? ?? 0);
      }

      final totalMarked =
          totalPresent + totalAbsent + totalLate + totalExcused;
      final attendanceRate =
          totalMarked > 0 ? ((totalPresent + totalLate) / totalMarked) * 100 : 0.0;

      return {
        'totalSessions': totalSessions,
        'totalPresent': totalPresent,
        'totalAbsent': totalAbsent,
        'totalLate': totalLate,
        'totalExcused': totalExcused,
        'attendanceRate': attendanceRate,
      };
    } catch (e) {
      return {
        'totalSessions': 0,
        'totalPresent': 0,
        'totalAbsent': 0,
        'totalLate': 0,
        'totalExcused': 0,
        'attendanceRate': 0.0,
      };
    }
  }

  // ============ HELPERS ============

  Future<void> _updateSessionCounts(String sessionId) async {
    try {
      final records = await getSessionRecords(sessionId);

      int totalStudents = records.length;
      int presentCount = 0;
      int absentCount = 0;
      int lateCount = 0;
      int excusedCount = 0;

      for (final record in records) {
        switch (record.status) {
          case AttendanceStatus.present:
            presentCount++;
            break;
          case AttendanceStatus.absent:
            absentCount++;
            break;
          case AttendanceStatus.late:
            lateCount++;
            break;
          case AttendanceStatus.excused:
            excusedCount++;
            break;
        }
      }

      await firestore.collection('attendance_sessions').doc(sessionId).update({
        'totalStudents': totalStudents,
        'presentCount': presentCount,
        'absentCount': absentCount,
        'lateCount': lateCount,
        'excusedCount': excusedCount,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Silently fail - counts will be updated on next sync
    }
  }
}
