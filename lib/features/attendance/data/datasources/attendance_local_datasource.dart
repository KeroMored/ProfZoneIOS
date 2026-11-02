// ignore_for_file: avoid_print

import 'package:drift/drift.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/database/app_database.dart';
import '../converters/attendance_converters.dart';
import '../models/attendance_session_model.dart';
import '../models/attendance_record_model.dart';
import '../models/attendance_record_local.dart';

abstract class AttendanceLocalDataSource {
  // Sessions
  Future<void> saveSession(AttendanceSessionModel session);
  Future<AttendanceSessionModel?> getSession(String sessionId);
  Future<List<AttendanceSessionModel>> getUnsyncedSessions();
  Future<List<AttendanceSessionModel>> getTeacherSessions(String teacherId);
  Future<void> markSessionSynced(String sessionId);
  Future<void> deleteSession(String sessionId);

  // Records
  Future<void> saveRecord(AttendanceRecordModel record);
  Future<AttendanceRecordModel?> getRecord(String recordId);
  Future<List<AttendanceRecordModel>> getSessionRecords(String sessionId);
  Future<List<AttendanceRecordModel>> getUnsyncedRecords();
  Future<void> markRecordSynced(String recordId);
  Future<void> deleteRecord(String recordId);

  // Sync Queue
  Future<int> getUnsyncedCount();
  Future<void> clearSyncedData();

  // Offline attendance - NEW improved methods
  Future<String> createOrResumeSession({
    required String groupId,
    required String groupName,
    required String teacherId,
    required DateTime sessionDate,
  });
  
  Future<void> closeSession(String sessionId);
  Future<AttendanceSessionModel?> getActiveSession(String groupId);
  Future<void> updateSessionStats(String sessionId);
  
  Future<void> recordAttendance({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String studentCode,
  });
  
  Future<int> getSessionAttendanceCount(String sessionId);
  Future<List<AttendanceRecordLocal>> getRecentAttendances(String sessionId, int limit);
  Future<bool> isStudentScanned(String sessionId, String studentId);
  Future<void> syncSession(String sessionId);
}

class AttendanceLocalDataSourceImpl implements AttendanceLocalDataSource {
  final AppDatabase db;

  AttendanceLocalDataSourceImpl({required this.db});

  // ============ SESSIONS ============

  @override
  Future<void> saveSession(AttendanceSessionModel session) async {
    await db.into(db.attendanceSessions).insert(
          sessionModelToCompanion(session),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<AttendanceSessionModel?> getSession(String sessionId) async {
    final result = await (db.select(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .getSingleOrNull();
    return result != null ? sessionFromDb(result) : null;
  }

  @override
  Future<List<AttendanceSessionModel>> getUnsyncedSessions() async {
    final results = await (db.select(db.attendanceSessions)
          ..where((tbl) => tbl.isSynced.equals(false)))
        .get();
    return results.map((e) => sessionFromDb(e)).toList();
  }

  @override
  Future<List<AttendanceSessionModel>> getTeacherSessions(String teacherId) async {
    final results = await (db.select(db.attendanceSessions)
          ..where((tbl) => tbl.teacherId.equals(teacherId))
          ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)]))
        .get();
    return results.map((e) => sessionFromDb(e)).toList();
  }

  @override
  Future<void> markSessionSynced(String sessionId) async {
    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .write(const AttendanceSessionsCompanion(
      isSynced: Value(true),
    ));
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    await (db.delete(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .go();
  }

  // ============ RECORDS ============

  @override
  Future<void> saveRecord(AttendanceRecordModel record) async {
    await db.into(db.attendanceRecords).insert(
          recordModelToCompanion(record),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<AttendanceRecordModel?> getRecord(String recordId) async {
    final result = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.recordId.equals(recordId)))
        .getSingleOrNull();
    return result != null ? recordFromDb(result) : null;
  }

  @override
  Future<List<AttendanceRecordModel>> getSessionRecords(String sessionId) async {
    final results = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .get();
    return results.map((e) => recordFromDb(e)).toList();
  }

  @override
  Future<List<AttendanceRecordModel>> getUnsyncedRecords() async {
    final results = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.isSynced.equals(false)))
        .get();
    return results.map((e) => recordFromDb(e)).toList();
  }

  @override
  Future<void> markRecordSynced(String recordId) async {
    await (db.update(db.attendanceRecords)
          ..where((tbl) => tbl.recordId.equals(recordId)))
        .write(const AttendanceRecordsCompanion(
      isSynced: Value(true),
    ));
  }

  @override
  Future<void> deleteRecord(String recordId) async {
    await (db.delete(db.attendanceRecords)
          ..where((tbl) => tbl.recordId.equals(recordId)))
        .go();
  }

  // ============ SYNC QUEUE ============

  @override
  Future<int> getUnsyncedCount() async {
    // ✅ Count ONLY unsynced sessions that have attendance records
    // الحصص اللي مفيهاش غياب أصلاً مش محتاجة تتزامن
    final sessions = await (db.select(db.attendanceSessions)
          ..where((tbl) => tbl.isSynced.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)])) // أحدث حصة أولاً
        .get();
    
    print('🔍 getUnsyncedCount: Found ${sessions.length} unsynced sessions (checking attendance records...)');
    
    // Filter: only count sessions with actual attendance records
    int validSessionsCount = 0;
    
    for (var session in sessions) {
      // Check if session has unsynced records
      final recordsCount = await (db.select(db.attendanceRecords)
            ..where((tbl) => tbl.sessionId.equals(session.sessionId))
            ..where((tbl) => tbl.isSynced.equals(false)))
          .get();
      
      if (recordsCount.isNotEmpty) {
        validSessionsCount++;
        
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final daysDiff = todayStart.difference(DateTime(
          session.sessionDate.year,
          session.sessionDate.month,
          session.sessionDate.day,
        )).inDays;
        
        if (daysDiff > 0) {
          print('   ⚠️ OLD Session: ${session.groupName} من $daysDiff يوم (${recordsCount.length} سجلات)');
        } else {
          print('   ✅ Today: ${session.groupName} (${recordsCount.length} سجلات)');
        }
      } else {
        print('   ⏭️ SKIP Session: ${session.groupName} (0 سجلات - لا تحتاج تزامن)');
      }
    }
    
    print('📊 Final count: $validSessionsCount sessions need sync (out of ${sessions.length} total unsynced)');
    return validSessionsCount;
  }
  
  Future<int> getUnsyncedSessionsCount() async {
    // Alias method for clarity
    return getUnsyncedCount();
  }

  @override
  Future<void> clearSyncedData() async {
    final oldDate = DateTime.now().subtract(const Duration(days: 30));

    await (db.delete(db.attendanceSessions)
          ..where((tbl) =>
              tbl.isSynced.equals(true) & tbl.createdAt.isSmallerThanValue(oldDate)))
        .go();

    await (db.delete(db.attendanceRecords)
          ..where((tbl) =>
              tbl.isSynced.equals(true) & tbl.createdAt.isSmallerThanValue(oldDate)))
        .go();
  }

  // ============ OFFLINE ATTENDANCE METHODS ============

  @override
  Future<void> recordAttendance({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String studentCode,
  }) async {
    final now = DateTime.now();
    final recordId = '${sessionId}_$studentId';

    // Get session to fetch teacherId and groupId
    final session = await (db.select(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .getSingleOrNull();

    if (session == null) throw Exception('Session not found');
    
    // Check if record already exists
    final existingRecord = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.recordId.equals(recordId)))
        .getSingleOrNull();
    
    if (existingRecord != null) {
      // Student already has attendance record, don't increment count
      print('⚠️ Student $studentId already has attendance record');
      return;
    }
    
    await db.into(db.attendanceRecords).insert(
          AttendanceRecordsCompanion.insert(
            recordId: recordId,
            sessionId: sessionId,
            teacherId: session.teacherId,
            teacherName: Value(session.teacherName), // ✅ Add teacherName
            studentId: studentId,
            studentName: studentName,
            studentCode: studentCode,
            groupId: session.groupId,
            groupName: Value(session.groupName), // ✅ Add groupName
            subject: Value(session.subject), // ✅ Add subject
            status: 'present',
            markedAt: now,
            scannedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
          mode: InsertMode.insert,
        );

    // Update session present count (only increment when new record)
    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .write(AttendanceSessionsCompanion(
      presentCount: Value(session.presentCount + 1),
      updatedAt: Value(now),
    ));
    
    // Mark session as unsynced when new attendance is added
    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .write(const AttendanceSessionsCompanion(
      isSynced: Value(false),
    ));
  }

  @override
  Future<int> getSessionAttendanceCount(String sessionId) async {
    final result = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .get();
    return result.length;
  }

  @override
  Future<List<AttendanceRecordLocal>> getRecentAttendances(
      String sessionId, int limit) async {
    final results = await (db.select(db.attendanceRecords)
          ..where((tbl) => tbl.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.desc(t.scannedAt)])
          ..limit(limit))
        .get();

    return results
        .map((record) => AttendanceRecordLocal(
              recordId: record.recordId,
              sessionId: record.sessionId,
              studentId: record.studentId,
              studentName: record.studentName,
              studentCode: record.studentCode,
              scannedAt: record.scannedAt,
              isSynced: record.isSynced,
            ))
        .toList()
        ;
  }

  @override
  Future<bool> isStudentScanned(String sessionId, String studentId) async {
    final result = await (db.select(db.attendanceRecords)
          ..where((tbl) =>
              tbl.sessionId.equals(sessionId) &
              tbl.studentId.equals(studentId)))
        .getSingleOrNull();

    return result != null;
  }

  @override
  Future<void> syncSession(String sessionId) async {
    try {
      print('🔄 Starting sync for session: $sessionId');
      
      // Get session data
      final session = await (db.select(db.attendanceSessions)
            ..where((tbl) => tbl.sessionId.equals(sessionId)))
          .getSingleOrNull();

      if (session == null) throw Exception('Session not found');

      // Get all UNSYNCED records for this session
      final unsyncedRecords = await (db.select(db.attendanceRecords)
            ..where((tbl) => tbl.sessionId.equals(sessionId))
            ..where((tbl) => tbl.isSynced.equals(false)))
          .get();

      if (unsyncedRecords.isEmpty) {
        print('ℹ️ No unsynced records for session $sessionId - marking as synced');
        
        // ✅ Mark session as synced even if no records (empty sessions don't need sync)
        final now = DateTime.now();
        await (db.update(db.attendanceSessions)
              ..where((tbl) => tbl.sessionId.equals(sessionId)))
            .write(AttendanceSessionsCompanion(
          isSynced: const Value(true),
          syncedAt: Value(now),
          updatedAt: Value(now),
        ));
        
        return;
      }

      print('📊 Found ${unsyncedRecords.length} unsynced records');

      // ============ PHASE 1: Upload to Firestore ============
      // ✅ Idempotent: using set() instead of checking existence
      // ✅ If record exists, it will be overwritten (no duplicates)
      
      final batch = FirebaseFirestore.instance.batch();
      final sessionRef = FirebaseFirestore.instance
          .collection('attendance_sessions')
          .doc(sessionId);

      // Check if session document exists (only once)
      final sessionDoc = await sessionRef.get();
      
      if (!sessionDoc.exists) {
        // First time sync - create session document
        print('📝 Creating new session document');
        batch.set(sessionRef, {
          'sessionId': sessionId,
          'groupId': session.groupId,
          'groupName': session.groupName,
          'teacherId': session.teacherId,
          'sessionDate': Timestamp.fromDate(session.sessionDate),
          'startTime': Timestamp.fromDate(session.startTime),
          'endTime': session.endTime != null
              ? Timestamp.fromDate(session.endTime!)
              : null,
          'status': session.status,
          'totalStudents': session.totalStudents,
          'presentCount': unsyncedRecords.length,
          'absentCount': session.absentCount,
          'lateCount': session.lateCount,
          'excusedCount': session.excusedCount,
          'notes': session.notes,
          'isSynced': true,
          'attendanceCount': unsyncedRecords.length,
          'totalSynced': unsyncedRecords.length, // ✅ Track total synced
          'createdAt': Timestamp.fromDate(session.createdAt),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
          'lastSyncedAt': Timestamp.fromDate(DateTime.now()),
        });
      } else {
        // Subsequent sync - update existing session document
        print('📝 Updating existing session document');
        
        // ✅ Simple approach: just update counts based on local unsynced records
        // Firebase will handle deduplication via recordId as document ID
        batch.update(sessionRef, {
          'attendanceCount': FieldValue.increment(unsyncedRecords.length),
          'presentCount': FieldValue.increment(unsyncedRecords.length),
          'totalSynced': FieldValue.increment(unsyncedRecords.length),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
          'lastSyncedAt': Timestamp.fromDate(DateTime.now()),
        });
      }

      // Add ALL unsynced records to Firestore (idempotent with set)
      // ✅ If record already exists, it will be overwritten (no duplicate)
      for (final record in unsyncedRecords) {
        final recordRef = FirebaseFirestore.instance
            .collection('attendance_records')
            .doc(record.recordId);
        
        batch.set(recordRef, {
          'recordId': record.recordId,
          'sessionId': record.sessionId,
          'studentId': record.studentId,
          'studentName': record.studentName,
          'studentCode': record.studentCode,
          'groupId': record.groupId,
          'teacherId': record.teacherId,
          'status': record.status,
          'markedAt': Timestamp.fromDate(record.markedAt),
          'scannedAt': Timestamp.fromDate(record.scannedAt),
          'markedBy': record.markedBy,
          'notes': record.notes,
          'createdAt': Timestamp.fromDate(record.createdAt),
          'updatedAt': Timestamp.fromDate(record.updatedAt),
        }, SetOptions(merge: false)); // ✅ Overwrite if exists
      }

      // ✅ CRITICAL: Commit batch (if fails, throw exception)
      print('⏳ Committing batch to Firestore...');
      await batch.commit();
      print('✅ Batch committed successfully');

      // ============ PHASE 2: Clean up SQLite ============
      // ✅ Only happens if Firestore upload succeeded
      // ✅ If this fails (crash/kill), next sync will be idempotent (no duplicates)
      
      print('🗑️ Deleting ${unsyncedRecords.length} records from SQLite...');
      for (final record in unsyncedRecords) {
        await (db.delete(db.attendanceRecords)
              ..where((tbl) => tbl.recordId.equals(record.recordId)))
            .go();
      }
      print('✅ Records deleted from SQLite');

      // Mark session as synced
      final now = DateTime.now();
      await (db.update(db.attendanceSessions)
            ..where((tbl) => tbl.sessionId.equals(sessionId)))
          .write(AttendanceSessionsCompanion(
        isSynced: const Value(true),
        syncedAt: Value(now),
        updatedAt: Value(now),
      ));
      
      print('✅ Session marked as synced');
    } catch (e, stackTrace) {
      print('❌ Sync failed for session $sessionId: $e');
      print('📚 Stack trace: $stackTrace');
      // ✅ Records remain in SQLite, can retry safely
      rethrow; // Propagate error to UI
    }
  }

  // ============ NEW SESSION MANAGEMENT METHODS ============

  @override
  Future<String> createOrResumeSession({
    required String groupId,
    required String groupName,
    required String teacherId,
    required DateTime sessionDate,
  }) async {
    // Check for active session TODAY
    final activeSession = await db.getActiveSession(groupId);

    if (activeSession != null) {
      // Resume existing session (same day)
      return activeSession.sessionId;
    }

    // Close any old active sessions (from previous days)
    await _closeOldSessions(groupId);

    // Create new session
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();

    await db.into(db.attendanceSessions).insert(
          AttendanceSessionsCompanion.insert(
            sessionId: sessionId,
            teacherId: teacherId,
            groupId: groupId,
            groupName: groupName,
            sessionDate: sessionDate,
            startTime: now,
            status: 'active',
            isActive: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return sessionId;
  }

  Future<void> _closeOldSessions(String groupId) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    
    // Close sessions from previous days
    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.groupId.equals(groupId))
          ..where((tbl) => tbl.isActive.equals(true))
          ..where((tbl) => tbl.sessionDate.isSmallerThanValue(todayStart)))
        .write(AttendanceSessionsCompanion(
      isActive: const Value(false),
      status: const Value('completed'),
      endTime: Value(now),
      updatedAt: Value(now),
    ));
  }

  @override
  Future<void> closeSession(String sessionId) async {
    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .write(AttendanceSessionsCompanion(
      isActive: const Value(false),
      status: const Value('completed'),
      endTime: Value(DateTime.now()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  @override
  Future<AttendanceSessionModel?> getActiveSession(String groupId) async {
    final result = await db.getActiveSession(groupId);
    return result != null ? sessionFromDb(result) : null;
  }

  @override
  Future<void> updateSessionStats(String sessionId) async {
    final count = await db.getSessionRecordsCount(sessionId);

    await (db.update(db.attendanceSessions)
          ..where((tbl) => tbl.sessionId.equals(sessionId)))
        .write(AttendanceSessionsCompanion(
      presentCount: Value(count),
      updatedAt: Value(DateTime.now()),
    ));
  }
}

