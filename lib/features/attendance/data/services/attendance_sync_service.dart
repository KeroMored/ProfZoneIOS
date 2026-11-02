import 'dart:async';

import '../../../../core/network/network_info.dart';
import '../../../../core/utils/logger.dart';
import '../datasources/attendance_local_datasource.dart';
import '../datasources/attendance_remote_datasource.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class AttendanceSyncService {
  final AttendanceLocalDataSource localDataSource;
  final AttendanceRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  StreamController<int>? _syncProgressController;
  Stream<int>? _syncProgressStream;
  bool _isSyncing = false;

  AttendanceSyncService({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.networkInfo,
  });

  Stream<int> get syncProgressStream {
    _syncProgressController ??= StreamController<int>.broadcast();
    _syncProgressStream ??= _syncProgressController!.stream;
    return _syncProgressStream!;
  }

  bool get isSyncing => _isSyncing;

  Future<SyncResult> syncAll() async {
    if (_isSyncing) {
      return SyncResult(
        success: false,
        sessionsSynced: 0,
        recordsSynced: 0,
        errors: ['Sync already in progress'],
      );
    }

    if (!await networkInfo.isConnected) {
      return SyncResult(
        success: false,
        sessionsSynced: 0,
        recordsSynced: 0,
        errors: ['No internet connection'],
      );
    }

    _isSyncing = true;
    _syncProgressController?.add(0);

    final errors = <String>[];
    int sessionsSynced = 0;
    int recordsSynced = 0;

    try {
      AppLogger.info('Starting attendance sync...');

      // 1. Sync sessions first
      final unsyncedSessions = await localDataSource.getUnsyncedSessions();
      AppLogger.info('Found ${unsyncedSessions.length} unsynced sessions');

      for (int i = 0; i < unsyncedSessions.length; i++) {
        try {
          final session = unsyncedSessions[i];

          // Check if session exists on server
          final existingSession = await remoteDataSource.getSession(session.id);

          if (existingSession == null) {
            // Create new session
            await remoteDataSource.createSession(session);
          } else {
            // Update existing session
            await remoteDataSource.updateSession(session);
          }

          // Mark as synced
          await localDataSource.markSessionSynced(session.id);
          sessionsSynced++;

          // Update progress
          final progress = ((i + 1) / unsyncedSessions.length * 50).toInt();
          _syncProgressController?.add(progress);

          AppLogger.info('Synced session: ${session.id}');
        } catch (e) {
          final error = 'Failed to sync session: $e';
          errors.add(error);
          AppLogger.error('Sync error', e);
        }
      }

      // 2. Sync records
      final unsyncedRecords = await localDataSource.getUnsyncedRecords();
      AppLogger.info('Found ${unsyncedRecords.length} unsynced records');

      for (int i = 0; i < unsyncedRecords.length; i++) {
        try {
          final record = unsyncedRecords[i];

          // Check if record exists on server
          final existingRecord = await remoteDataSource.getStudentRecord(
            sessionId: record.sessionId,
            studentId: record.studentId,
          );

          if (existingRecord == null) {
            // Create new record
            await remoteDataSource.createRecord(record);
          } else {
            // Update existing record (conflict resolution)
            // Use latest timestamp
            if (record.updatedAt.isAfter(existingRecord.updatedAt)) {
              await remoteDataSource.updateRecord(record);
            }
          }

          // Mark as synced
          await localDataSource.markRecordSynced(record.id);
          recordsSynced++;

          // Update progress
          final progress =
              50 + ((i + 1) / unsyncedRecords.length * 50).toInt();
          _syncProgressController?.add(progress);

          AppLogger.info('Synced record: ${record.id}');
        } catch (e) {
          final error = 'Failed to sync record: $e';
          errors.add(error);
          AppLogger.error('Sync error', e);
        }
      }

      // 3. Clean up old synced data
      await localDataSource.clearSyncedData();

      _syncProgressController?.add(100);

      AppLogger.info(
        'Sync completed: $sessionsSynced sessions, $recordsSynced records',
      );

      return SyncResult(
        success: errors.isEmpty,
        sessionsSynced: sessionsSynced,
        recordsSynced: recordsSynced,
        errors: errors,
      );
    } catch (e) {
      AppLogger.error('Sync failed', e);
      return SyncResult(
        success: false,
        sessionsSynced: sessionsSynced,
        recordsSynced: recordsSynced,
        errors: [e.toString()],
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> scheduleAutoSync() async {
    // Auto-sync when network becomes available
    networkInfo.onStatusChange.listen((status) async {
      if (status == InternetStatus.connected) {
        final unsyncedCount = await localDataSource.getUnsyncedCount();
        if (unsyncedCount > 0) {
          AppLogger.info('Network available, auto-syncing...');
          await syncAll();
        }
      }
    });
  }

  Future<int> getUnsyncedCount() async {
    return await localDataSource.getUnsyncedCount();
  }

  void dispose() {
    _syncProgressController?.close();
  }
}

class SyncResult {
  final bool success;
  final int sessionsSynced;
  final int recordsSynced;
  final List<String> errors;

  SyncResult({
    required this.success,
    required this.sessionsSynced,
    required this.recordsSynced,
    required this.errors,
  });

  int get totalSynced => sessionsSynced + recordsSynced;

  bool get hasErrors => errors.isNotEmpty;

  String get message {
    if (success) {
      return 'Synced $totalSynced items successfully';
    } else if (errors.isNotEmpty) {
      return 'Sync failed: ${errors.first}';
    } else {
      return 'Sync completed with warnings';
    }
  }
}
