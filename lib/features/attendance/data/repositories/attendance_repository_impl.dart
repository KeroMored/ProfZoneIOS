import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/attendance_local_datasource.dart';
import '../datasources/attendance_remote_datasource.dart';
import '../models/attendance_record_model.dart';
import '../models/attendance_session_model.dart';
import '../services/attendance_sync_service.dart';

abstract class AttendanceRepository {
  // Sessions - Offline First
  Future<Either<Failure, AttendanceSessionModel>> createSession(
    AttendanceSessionModel session,
  );
  Future<Either<Failure, void>> updateSession(AttendanceSessionModel session);
  Future<Either<Failure, AttendanceSessionModel?>> getSession(String sessionId);
  Future<Either<Failure, List<AttendanceSessionModel>>> getSessions({
    required String teacherId,
    String? groupId,
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<Either<Failure, void>> completeSession(String sessionId);
  Future<Either<Failure, void>> deleteSession(String sessionId);

  // Records - Offline First
  Future<Either<Failure, AttendanceRecordModel>> markAttendance(
    AttendanceRecordModel record,
  );
  Future<Either<Failure, void>> updateAttendance(AttendanceRecordModel record);
  Future<Either<Failure, List<AttendanceRecordModel>>> getSessionRecords(
    String sessionId,
  );
  Future<Either<Failure, AttendanceRecordModel?>> getStudentRecord({
    required String sessionId,
    required String studentId,
  });

  // Statistics
  Future<Either<Failure, Map<String, dynamic>>> getStudentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Either<Failure, Map<String, dynamic>>> getGroupStats({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  });

  // Sync
  Future<Either<Failure, SyncResult>> syncAttendance();
  Future<Either<Failure, int>> getUnsyncedCount();
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  final AttendanceLocalDataSource localDataSource;
  final AttendanceRemoteDataSource remoteDataSource;
  final AttendanceSyncService syncService;
  final NetworkInfo networkInfo;

  AttendanceRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.syncService,
    required this.networkInfo,
  });

  // ============ SESSIONS ============

  @override
  Future<Either<Failure, AttendanceSessionModel>> createSession(
    AttendanceSessionModel session,
  ) async {
    try {
      // Save locally first (offline-first)
      final localSession = session;
      await localDataSource.saveSession(localSession);

      // Try to sync online if connected
      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.createSession(session);
          await localDataSource.markSessionSynced(session.id);
        } catch (e) {
          // Keep in sync queue if upload fails
        }
      }

      return Right(session);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSession(
    AttendanceSessionModel session,
  ) async {
    try {
      // Update locally first
      final localSession = session;
      await localDataSource.saveSession(localSession);

      // Try to sync online if connected
      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.updateSession(session);
          await localDataSource.markSessionSynced(session.id);
        } catch (e) {
          // Keep in sync queue
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AttendanceSessionModel?>> getSession(
    String sessionId,
  ) async {
    try {
      // Try local first
      final localSession = await localDataSource.getSession(sessionId);
      if (localSession != null) {
        return Right(localSession);
      }

      // Fetch from server if connected
      if (await networkInfo.isConnected) {
        try {
          final session = await remoteDataSource.getSession(sessionId);
          if (session != null) {
            // Cache locally
            await localDataSource.saveSession(session);
          }
          return Right(session);
        } catch (e) {
          return Left(ServerFailure(e.toString()));
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AttendanceSessionModel>>> getSessions({
    required String teacherId,
    String? groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      // Get from local database
      final localSessions =
          await localDataSource.getTeacherSessions(teacherId);
      
      // Filter by group if specified
      var sessions = localSessions;
      
      if (groupId != null) {
        sessions = sessions.where((s) => s.groupId == groupId).toList();
      }
      
      if (startDate != null) {
        sessions = sessions.where((s) => s.sessionDate.isAfter(startDate) || 
          s.sessionDate.isAtSameMomentAs(startDate)).toList();
      }
      
      if (endDate != null) {
        sessions = sessions.where((s) => s.sessionDate.isBefore(endDate) || 
          s.sessionDate.isAtSameMomentAs(endDate)).toList();
      }

      // Fetch latest from server if connected (background refresh)
      if (await networkInfo.isConnected) {
        try {
          final remoteSessions = await remoteDataSource.getSessions(
            teacherId: teacherId,
            groupId: groupId,
            startDate: startDate,
            endDate: endDate,
          );

          // Update local cache
          for (final session in remoteSessions) {
            await localDataSource.saveSession(session);
          }

          return Right(remoteSessions);
        } catch (e) {
          // Return local data if remote fails
        }
      }

      return Right(sessions);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> completeSession(String sessionId) async {
    try {
      final localSession = await localDataSource.getSession(sessionId);
      if (localSession != null) {
        final updatedSession = localSession.copyWith(
          status: SessionStatus.completed,
          endTime: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await localDataSource.saveSession(updatedSession);
      }

      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.completeSession(sessionId);
          await localDataSource.markSessionSynced(sessionId);
        } catch (e) {
          // Keep in sync queue
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteSession(String sessionId) async {
    try {
      await localDataSource.deleteSession(sessionId);

      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.deleteSession(sessionId);
        } catch (e) {
          // Session deleted locally, will not sync
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // ============ RECORDS ============

  @override
  Future<Either<Failure, AttendanceRecordModel>> markAttendance(
    AttendanceRecordModel record,
  ) async {
    try {
      // Save locally first (offline-first)
      final localRecord = record;
      await localDataSource.saveRecord(localRecord);

      // Update session counts locally
      await _updateSessionCountsLocally(record.sessionId);

      // Try to sync online if connected
      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.createRecord(record);
          await localDataSource.markRecordSynced(record.id);
        } catch (e) {
          // Keep in sync queue
        }
      }

      return Right(record);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateAttendance(
    AttendanceRecordModel record,
  ) async {
    try {
      final localRecord = record;
      await localDataSource.saveRecord(localRecord);

      await _updateSessionCountsLocally(record.sessionId);

      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.updateRecord(record);
          await localDataSource.markRecordSynced(record.id);
        } catch (e) {
          // Keep in sync queue
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AttendanceRecordModel>>> getSessionRecords(
    String sessionId,
  ) async {
    try {
      // ✅ ALWAYS get local records first
      final localRecords = await localDataSource.getSessionRecords(sessionId);
      
      // ✅ Merge with server if connected
      if (await networkInfo.isConnected) {
        try {
          final remoteRecords = await remoteDataSource.getSessionRecords(sessionId);

          // ✅ Create a map to merge records (local overrides remote)
          final Map<String, AttendanceRecordModel> recordsMap = {};
          
          // Add remote records first
          for (final record in remoteRecords) {
            recordsMap[record.studentId] = record;
            // Update local cache
            await localDataSource.saveRecord(record);
          }
          
          // ✅ Override with local records (these are newer/unsynced)
          for (final record in localRecords) {
            recordsMap[record.studentId] = record;
          }

          return Right(recordsMap.values.toList());
        } catch (e) {
          // Return local data if remote fails
          print('⚠️ Remote fetch failed, using local records: $e');
        }
      }

      // Return local records (offline or remote failed)
      return Right(localRecords);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AttendanceRecordModel?>> getStudentRecord({
    required String sessionId,
    required String studentId,
  }) async {
    try {
      final records = await localDataSource.getSessionRecords(sessionId);
      final record = records.where((r) => r.studentId == studentId).firstOrNull;

      if (record != null) {
        return Right(record);
      }

      if (await networkInfo.isConnected) {
        try {
          final remoteRecord = await remoteDataSource.getStudentRecord(
            sessionId: sessionId,
            studentId: studentId,
          );
          return Right(remoteRecord);
        } catch (e) {
          return Left(ServerFailure(e.toString()));
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // ============ STATISTICS ============

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStudentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final stats = await remoteDataSource.getStudentAttendanceStats(
        teacherId: teacherId,
        studentId: studentId,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(stats);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getGroupStats({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final stats = await remoteDataSource.getGroupAttendanceStats(
        groupId: groupId,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(stats);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ SYNC ============

  @override
  Future<Either<Failure, SyncResult>> syncAttendance() async {
    try {
      final result = await syncService.syncAll();
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> getUnsyncedCount() async {
    try {
      final count = await localDataSource.getUnsyncedCount();
      return Right(count);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  // ============ HELPERS ============

  Future<void> _updateSessionCountsLocally(String sessionId) async {
    try {
      final localRecords = await localDataSource.getSessionRecords(sessionId);
      final localSession = await localDataSource.getSession(sessionId);

      if (localSession != null) {
        int presentCount = 0;
        int absentCount = 0;
        int lateCount = 0;
        int excusedCount = 0;

        for (final record in localRecords) {
          switch (record.status.name.toLowerCase()) {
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

        final updatedSession = localSession.copyWith(
          totalStudents: localRecords.length,
          presentCount: presentCount,
          absentCount: absentCount,
          lateCount: lateCount,
          excusedCount: excusedCount,
          updatedAt: DateTime.now(),
        );

        await localDataSource.saveSession(updatedSession);
      }
    } catch (e) {
      // Silently fail - counts will be updated on next operation
    }
  }
}
