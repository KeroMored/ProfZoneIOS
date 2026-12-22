// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/datasources/attendance_local_datasource.dart';
import '../../data/models/attendance_session_model.dart';
import '../../data/models/attendance_record_model.dart';
import '../../../../core/network/network_info.dart';

class SyncResult {
  final int totalSessions;
  final int successCount;
  final int failedCount;
  final List<String> failedSessionIds;
  final Duration duration;
  
  bool get isComplete => failedCount == 0;
  bool get isPartial => successCount > 0 && failedCount > 0;
  bool get isFailed => successCount == 0 && failedCount > 0;
  
  SyncResult({
    required this.totalSessions,
    required this.successCount,
    required this.failedCount,
    required this.failedSessionIds,
    required this.duration,
  });
}

class BulkSyncService {
  final AttendanceLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  BulkSyncService({
    required this.localDataSource,
    required this.networkInfo,
  });

  Future<SyncResult> syncAllSessions({
    required Function(int synced, int total) onProgress,
  }) async {
    print('🔍 BulkSyncService: Fetching unsynced sessions...');
    final startTime = DateTime.now();
    
    // 1. Get unsynced sessions FIRST (before network check)
    List<AttendanceSessionModel> unsyncedSessions = [];
    try {
      unsyncedSessions = await localDataSource.getUnsyncedSessions();
      print('📊 BulkSyncService: Found ${unsyncedSessions.length} unsynced sessions');
    } catch (e) {
      print('❌ BulkSyncService: Error fetching unsynced sessions: $e');
      throw Exception('فشل في جلب الحصص غير المزامنة: $e');
    }
    
    final totalSessions = unsyncedSessions.length;
    
    // 2. If no sessions to sync, return immediately (no need to check network)
    if (totalSessions == 0) {
      print('ℹ️ BulkSyncService: No sessions to sync, returning empty result');
      return SyncResult(
        totalSessions: 0,
        successCount: 0,
        failedCount: 0,
        failedSessionIds: [],
        duration: Duration.zero,
      );
    }
    
    // 3. NOW check network (only if there are sessions to sync)
    print('🔍 BulkSyncService: Checking network...');
    bool isConnected = false;
    try {
      isConnected = await networkInfo.isConnected;
      print('🔍 BulkSyncService: Network check result: $isConnected');
    } catch (e) {
      print('⚠️ BulkSyncService: Network check error: $e');
      isConnected = false;
    }
    
    if (!isConnected) {
      print('❌ BulkSyncService: No internet connection detected');
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
    
    print('🚀 BulkSyncService: Starting sync of $totalSessions sessions...');
    int successCount = 0;
    int failedCount = 0;
    final failedSessionIds = <String>[];
    
    for (int i = 0; i < unsyncedSessions.length; i++) {
      try {
        final session = unsyncedSessions[i];
        
        // Get all records for this session
        final records = await localDataSource.getSessionRecords(session.id);
        
        // Sync to Firestore
        await _syncSessionToFirestore(session, records);
        
        // Mark session as synced
        await localDataSource.markSessionSynced(session.id);
        
        // ✅ FIX: DON'T delete records - keep them for display
        // Records stay in SQLite, getSessionRecords will merge local+remote
        // This way teacher can see old records even after sync
        
        successCount++;
        onProgress(successCount + failedCount, totalSessions);
      } catch (e) {
        print('❌ Error syncing session ${unsyncedSessions[i].id}: $e');
        failedCount++;
        failedSessionIds.add(unsyncedSessions[i].id);
        onProgress(successCount + failedCount, totalSessions);
        // Continue with next session
      }
    }
    
    final duration = DateTime.now().difference(startTime);
    
    return SyncResult(
      totalSessions: totalSessions,
      successCount: successCount,
      failedCount: failedCount,
      failedSessionIds: failedSessionIds,
      duration: duration,
    );
  }

  Future<void> _syncSessionToFirestore(
    AttendanceSessionModel session,
    List<AttendanceRecordModel> records,
  ) async {
    try {
      print('🔄 Syncing session ${session.id} with ${records.length} records');
      
      if (records.isEmpty) {
        print('ℹ️ No records to sync for session ${session.id}');
        return;
      }
      
      // ✅ Validate all records before syncing
      final validRecords = <AttendanceRecordModel>[];
      for (final record in records) {
        if (_isRecordValid(record)) {
          validRecords.add(record);
        } else {
          print('⚠️ Skipping invalid record: studentId=${record.studentId}, name=${record.studentName}');
        }
      }
      
      if (validRecords.isEmpty) {
        print('⚠️ No valid records to sync for session ${session.id}');
        throw Exception('لا توجد سجلات صالحة للمزامنة في هذه الحصة');
      }
      
      final batch = FirebaseFirestore.instance.batch();
      
      final sessionRef = FirebaseFirestore.instance
          .collection('attendance_sessions')
          .doc(session.id);
      
      // Check if session exists (only once)
      final sessionDoc = await sessionRef.get();
      
      if (!sessionDoc.exists) {
        // First sync - create document with initial count
        print('📝 Creating new session document');
        batch.set(sessionRef, {
          'sessionId': session.id,
          'groupId': session.groupId,
          'groupName': session.groupName,
          'teacherId': session.teacherId,
          'sessionDate': Timestamp.fromDate(session.sessionDate),
          'startTime': Timestamp.fromDate(session.startTime),
          'endTime': session.endTime != null
              ? Timestamp.fromDate(session.endTime!)
              : null,
          'status': session.status.name,
          'totalStudents': session.totalStudents,
          'presentCount': validRecords.length,
          'absentCount': session.absentCount,
          'lateCount': session.lateCount,
          'excusedCount': session.excusedCount,
          'notes': session.notes,
          'isSynced': true,
          'attendanceCount': validRecords.length,
          'totalSynced': validRecords.length, // ✅ Track total synced
          'createdAt': Timestamp.fromDate(session.createdAt),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
          'lastSyncedAt': Timestamp.fromDate(DateTime.now()),
        });
      } else {
        // ✅ Session exists - check for already synced records
        print('📝 Updating existing session document');
        
        // Sample check: get existing records (limit to avoid large queries)
        final existingRecordsSnapshot = await FirebaseFirestore.instance
            .collection('attendance_records')
            .where('sessionId', isEqualTo: session.id)
            .where('studentId', whereIn: validRecords.take(10).map((r) => r.studentId).toList())
            .get();
        
        final existingStudentIds = existingRecordsSnapshot.docs
            .map((doc) => doc.data()['studentId'] as String)
            .toSet();
        
        // Count only truly new records
        final newRecordsCount = validRecords
            .where((r) => !existingStudentIds.contains(r.studentId))
            .length;
        
        if (newRecordsCount > 0) {
          batch.update(sessionRef, {
            'attendanceCount': FieldValue.increment(newRecordsCount),
            'presentCount': FieldValue.increment(newRecordsCount),
            'totalSynced': FieldValue.increment(newRecordsCount),
            'updatedAt': Timestamp.fromDate(DateTime.now()),
            'lastSyncedAt': Timestamp.fromDate(DateTime.now()),
          });
        } else {
          // All records already exist, just update timestamp
          batch.update(sessionRef, {
            'updatedAt': Timestamp.fromDate(DateTime.now()),
            'lastSyncedAt': Timestamp.fromDate(DateTime.now()),
          });
        }
      }
      
      // ✅ Add ALL valid records (idempotent with set)
      // If record exists, it will be overwritten (no duplicate)
      for (final record in validRecords) {
        try {
          final recordRef = FirebaseFirestore.instance
              .collection('attendance_records')
              .doc(record.id);
          
          batch.set(recordRef, {
            'recordId': record.id,
            'sessionId': record.sessionId,
            'studentId': record.studentId,
            'studentName': record.studentName,
            'studentCode': record.studentCode.isEmpty ? '' : record.studentCode,
            'groupId': record.groupId,
            'groupName': record.groupName,
            'teacherId': record.teacherId,
            'teacherName': record.teacherName.isEmpty ? '' : record.teacherName,
            'subject': record.subject,
            'sessionDate': Timestamp.fromDate(session.sessionDate),
            'status': record.status.name,
            'markedAt': Timestamp.fromDate(record.markedAt),
            'markedBy': record.markedBy,
            'notes': record.notes,
            'createdAt': Timestamp.fromDate(record.createdAt),
            'updatedAt': Timestamp.fromDate(record.updatedAt),
          }, SetOptions(merge: false)); // ✅ Overwrite if exists
        } catch (e) {
          print('⚠️ Error preparing record ${record.id}: $e');
          // Continue with other records
        }
      }
      
      // ✅ CRITICAL: Commit batch (if fails, throw exception)
      print('⏳ Committing batch to Firestore...');
      await batch.commit();
      print('✅ Batch committed successfully for ${validRecords.length} records');
    } catch (e, stackTrace) {
      print('❌ Sync to Firestore failed: $e');
      print('📚 Stack trace: $stackTrace');
      
      // ✅ Convert technical errors to user-friendly messages
      String userMessage = 'فشلت المزامنة';
      if (e.toString().contains('permission') || e.toString().contains('PERMISSION_DENIED')) {
        userMessage = 'لا توجد صلاحية للمزامنة';
      } else if (e.toString().contains('network') || e.toString().contains('UNAVAILABLE')) {
        userMessage = 'فشل الاتصال بالإنترنت';
      } else if (e.toString().contains('deadline') || e.toString().contains('DEADLINE_EXCEEDED')) {
        userMessage = 'انتهت مهلة المزامنة، حاول مرة أخرى';
      }
      
      throw Exception(userMessage); // ✅ Throw user-friendly error
    }
  }

  /// ✅ Validate record data before syncing
  bool _isRecordValid(AttendanceRecordModel record) {
    if (record.studentId.isEmpty) {
      print('⚠️ Invalid record: empty studentId');
      return false;
    }
    if (record.studentName.isEmpty) {
      print('⚠️ Invalid record: empty studentName');
      return false;
    }
    if (record.sessionId.isEmpty) {
      print('⚠️ Invalid record: empty sessionId');
      return false;
    }
    return true;
  }
}
