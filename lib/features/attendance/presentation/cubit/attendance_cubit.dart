// ignore_for_file: avoid_print

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/network_info.dart';
import '../../data/models/attendance_record_model.dart';
import '../../data/models/attendance_session_model.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../../data/services/attendance_sync_service.dart';
import '../../domain/services/bulk_sync_service.dart';
import 'attendance_state.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  final AttendanceRepository repository;
  final AttendanceSyncService syncService;
  final NetworkInfo networkInfo;
  final Uuid uuid;
  final BulkSyncService? bulkSyncService;

  StreamSubscription? _syncSubscription;
  StreamSubscription? _networkSubscription;

  String? _currentSessionId;
  String? _currentTeacherId;

  AttendanceCubit({
    required this.repository,
    required this.syncService,
    required this.networkInfo,
    required this.uuid,
    this.bulkSyncService,
  }) : super(AttendanceInitial()) {
    _initializeSyncListener();
    _initializeNetworkListener();
  }

  void _initializeSyncListener() {
    _syncSubscription = syncService.syncProgressStream.listen((progress) {
      // ✅ Check if cubit is closed before emitting
      if (!isClosed && progress < 100) {
        emit(SyncInProgress(progress));
      }
    });
  }

  void _initializeNetworkListener() {
    // Network listener disabled - sync only on manual button press
    // Users will manually trigger sync via the "مزامنة الآن" button
  }

  // ============ SESSION MANAGEMENT ============

  Future<void> createSession({
    required String teacherId,
    String teacherName = 'غير معروف',
    required String groupId,
    required String groupName,
    required String subject,
    int totalStudents = 0,
  }) async {
    emit(SessionCreating());

    final session = AttendanceSessionModel(
      id: uuid.v4(),
      teacherId: teacherId,
      teacherName: teacherName,
      groupId: groupId,
      groupName: groupName,
      subject: subject,
      sessionDate: DateTime.now(),
      startTime: DateTime.now(),
      status: SessionStatus.active,
      totalStudents: totalStudents,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final result = await repository.createSession(session);

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (createdSession) {
        _currentSessionId = createdSession.id;
        _currentTeacherId = teacherId;
        emit(SessionCreated(createdSession));
        loadActiveSession(createdSession.id);
      },
    );
  }

  Future<void> loadActiveSession(String sessionId) async {
    _currentSessionId = sessionId;
    emit(AttendanceLoading());

    final sessionResult = await repository.getSession(sessionId);
    final recordsResult = await repository.getSessionRecords(sessionId);
    final unsyncedCount = await _getUnsyncedCount();

    sessionResult.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (session) {
        if (session == null) {
          emit(const AttendanceError('Session not found'));
          return;
        }

        recordsResult.fold(
          (failure) => emit(AttendanceError(failure.message)),
          (records) => emit(SessionActive(
            session: session,
            records: records,
            unsyncedCount: unsyncedCount,
          )),
        );
      },
    );
  }

  Future<void> loadSessions({
    required String teacherId,
    String? groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(AttendanceLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getSessions(
      teacherId: teacherId,
      groupId: groupId,
      startDate: startDate,
      endDate: endDate,
    );

    final unsyncedCount = await _getUnsyncedCount();

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (sessions) => emit(SessionsLoaded(
        sessions: sessions,
        unsyncedCount: unsyncedCount,
      )),
    );
  }

  Future<void> completeSession(String sessionId) async {
    final result = await repository.completeSession(sessionId);

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (_) {
        emit(SessionCompleted());
        if (_currentTeacherId != null) {
          loadSessions(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  Future<void> deleteSession(String sessionId) async {
    final result = await repository.deleteSession(sessionId);

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (_) {
        if (_currentTeacherId != null) {
          loadSessions(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  // ============ ATTENDANCE MARKING ============

  Future<void> markAttendance({
    required String sessionId,
    required String teacherId,
    String teacherName = 'غير معروف',
    required String studentId,
    required String studentName,
    required String studentCode,
    required String groupId,
    String groupName = 'غير معروف',
    String subject = '',
    required AttendanceStatus status,
    String markedBy = 'manual',
    String? notes,
  }) async {
    emit(AttendanceMarking());

    // Check if already marked
    final existingResult = await repository.getStudentRecord(
      sessionId: sessionId,
      studentId: studentId,
    );

    await existingResult.fold(
      (failure) async {
        emit(AttendanceError(failure.message));
      },
      (existingRecord) async {
        if (existingRecord != null) {
          // Update existing record
          final updatedRecord = existingRecord.copyWith(
            status: status,
            markedAt: DateTime.now(),
            markedBy: markedBy,
            notes: notes,
            updatedAt: DateTime.now(),
          );

          final updateResult = await repository.updateAttendance(updatedRecord);

          updateResult.fold(
            (failure) => emit(AttendanceError(failure.message)),
            (_) {
              emit(AttendanceMarked(updatedRecord));
              loadActiveSession(sessionId);
            },
          );
        } else {
          // Create new record
          final record = AttendanceRecordModel(
            id: uuid.v4(),
            sessionId: sessionId,
            teacherId: teacherId,
            teacherName: teacherName,
            studentId: studentId,
            studentName: studentName,
            studentCode: studentCode,
            groupId: groupId,
            groupName: groupName,
            subject: subject,
            status: status,
            markedAt: DateTime.now(),
            markedBy: markedBy,
            notes: notes,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          final result = await repository.markAttendance(record);

          result.fold(
            (failure) => emit(AttendanceError(failure.message)),
            (createdRecord) {
              emit(AttendanceMarked(createdRecord));
              loadActiveSession(sessionId);
            },
          );
        }
      },
    );
  }

  Future<void> markAttendanceByQR({
    required String sessionId,
    required String teacherId,
    required String qrData,
    required String groupId,
  }) async {
    // QR data validation and student lookup would happen here
    // For now, emit scanning state
    emit(QRScanning());
    
    // TODO: Implement QR validation and student lookup
    // This should integrate with the existing QR system
    
    emit(const AttendanceError('QR scanning not fully implemented'));
  }

  Future<void> updateAttendanceStatus({
    required String recordId,
    required String sessionId,
    required AttendanceStatus newStatus,
    String? notes,
  }) async {
    final recordsResult = await repository.getSessionRecords(sessionId);

    await recordsResult.fold(
      (failure) async => emit(AttendanceError(failure.message)),
      (records) async {
        final record = records.where((r) => r.id == recordId).firstOrNull;

        if (record == null) {
          emit(const AttendanceError('Record not found'));
          return;
        }

        final updatedRecord = record.copyWith(
          status: newStatus,
          notes: notes,
          updatedAt: DateTime.now(),
        );

        final result = await repository.updateAttendance(updatedRecord);

        result.fold(
          (failure) => emit(AttendanceError(failure.message)),
          (_) {
            emit(AttendanceUpdated());
            loadActiveSession(sessionId);
          },
        );
      },
    );
  }

  // ============ STATISTICS ============

  Future<void> loadStudentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(StatisticsLoading());

    final result = await repository.getStudentStats(
      teacherId: teacherId,
      studentId: studentId,
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (stats) => emit(StatisticsLoaded(stats)),
    );
  }

  Future<void> loadGroupStats({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(StatisticsLoading());

    final result = await repository.getGroupStats(
      groupId: groupId,
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (stats) => emit(StatisticsLoaded(stats)),
    );
  }

  // ============ SYNC ============

  Future<void> syncAttendance() async {
    if (syncService.isSyncing) {
      return;
    }

    if (!await networkInfo.isConnected) {
      emit(const AttendanceError('No internet connection'));
      return;
    }

    final result = await repository.syncAttendance();

    result.fold(
      (failure) => emit(SyncFailed(failure.message)),
      (syncResult) {
        emit(SyncCompleted(syncResult));
        
        // Reload current view
        if (_currentSessionId != null) {
          loadActiveSession(_currentSessionId!);
        } else if (_currentTeacherId != null) {
          loadSessions(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  /// Load unsynced sessions count
  Future<void> loadUnsyncedCount() async {
    final count = await _getUnsyncedCount();
    print('📊 Unsynced count: $count');
    // ✅ Always check if cubit is still active before emitting
    if (!isClosed) {
      emit(OfflineMode(count));
    }
  }

  /// Bulk sync all unsynced sessions using BulkSyncService
  Future<void> bulkSyncSessions() async {
    print('🔄 bulkSyncSessions called');
    
    if (bulkSyncService == null) {
      print('❌ BulkSyncService is null');
      emit(const AttendanceError('خدمة المزامنة غير متوفرة'));
      return;
    }

    try {
      print('✅ Checking for unsynced sessions...');
      
      // Check if there are any sessions to sync FIRST
      final unsyncedCount = await _getUnsyncedCount();
      
      if (unsyncedCount == 0) {
        print('ℹ️ No sessions to sync');
        emit(const AttendanceError('لا توجد حصص للمزامنة'));
        return;
      }
      
      print('📊 Found $unsyncedCount unsynced sessions, starting sync...');
      
      // Show loading state (button will show loading)
      emit(const SyncInProgress(0));
      
      final result = await bulkSyncService!.syncAllSessions(
        onProgress: (synced, total) {
          final progress = ((synced / total) * 100).toInt();
          print('📊 Progress: $progress% ($synced/$total)');
          // ✅ Check if cubit is still active before emitting
          if (!isClosed) {
            emit(SyncInProgress(progress));
          }
        },
      );

      print('✅ Sync completed: ${result.successCount}/${result.totalSessions}');
      
      // ✅ Check if cubit is still active before emitting
      if (isClosed) {
        print('⚠️ Cubit closed, skipping state emit');
        return;
      }
      
      // ✅ Check if sync had any success
      if (result.successCount == 0 && result.failedCount > 0) {
        // All failed - show error with retry option
        emit(SyncFailed('فشلت مزامنة جميع الحصص (${result.failedCount}). تحقق من الاتصال بالإنترنت وحاول مرة أخرى.'));
      } else if (result.failedCount > 0) {
        // Partial success - show warning
        emit(BulkSyncCompleted(result));
        // TODO: Could show snackbar here: "تمت مزامنة ${result.successCount} من ${result.totalSessions}، فشل ${result.failedCount}"
      } else {
        // Full success
        emit(BulkSyncCompleted(result));
      }

      // ✅ IMPORTANT: Do NOT reload here - let the UI handle it
      // The UI should listen to BulkSyncCompleted and refresh if needed
      // Reloading here causes crashes if user navigates away during sync
      
      print('✅ Sync state emitted successfully');
    } catch (e, stackTrace) {
      print('❌ Sync failed: $e');
      print('📚 Stack trace: $stackTrace');
      
      // ✅ User-friendly error message
      String errorMessage = 'فشلت المزامنة: ';
      if (e.toString().contains('لا يوجد اتصال بالإنترنت')) {
        errorMessage = 'لا يوجد اتصال بالإنترنت. تحقق من الاتصال وحاول مرة أخرى.';
      } else if (e.toString().contains('صلاحية')) {
        errorMessage = 'لا توجد صلاحية للمزامنة. تواصل مع المسؤول.';
      } else if (e.toString().contains('Exception:')) {
        // Extract message after "Exception:"
        errorMessage = e.toString().replaceFirst('Exception:', '').trim();
      } else {
        errorMessage += e.toString();
      }
      
      // ✅ Check if cubit is still active before emitting error
      if (!isClosed) {
        emit(SyncFailed(errorMessage));
      }
      
      // ✅ Do NOT reload here - let the UI handle it after sync completes
      print('⚠️ Sync error handled: $errorMessage');
    }
  }

  Future<int> _getUnsyncedCount() async {
    final result = await repository.getUnsyncedCount();
    return result.fold((failure) => 0, (count) => count);
  }

  Future<void> checkUnsyncedCount() async {
    final count = await _getUnsyncedCount();
    if (count > 0) {
      emit(OfflineMode(count));
    }
  }

  // ============ HELPERS ============

  void startQRScanning() {
    emit(QRScanReady());
  }

  void refresh() {
    if (_currentSessionId != null) {
      loadActiveSession(_currentSessionId!);
    } else if (_currentTeacherId != null) {
      loadSessions(teacherId: _currentTeacherId!);
    }
  }

  @override
  Future<void> close() {
    _syncSubscription?.cancel();
    _networkSubscription?.cancel();
    return super.close();
  }
}
