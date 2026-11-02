import 'package:equatable/equatable.dart';

import '../../data/models/attendance_record_model.dart';
import '../../data/models/attendance_session_model.dart';
import '../../data/services/attendance_sync_service.dart' as sync_service;
import '../../domain/services/bulk_sync_service.dart' show SyncResult;

abstract class AttendanceState extends Equatable {
  const AttendanceState();

  @override
  List<Object?> get props => [];
}

class AttendanceInitial extends AttendanceState {}

class AttendanceLoading extends AttendanceState {}

// Session States
class SessionCreating extends AttendanceState {}

class SessionCreated extends AttendanceState {
  final AttendanceSessionModel session;

  const SessionCreated(this.session);

  @override
  List<Object?> get props => [session];
}

class SessionActive extends AttendanceState {
  final AttendanceSessionModel session;
  final List<AttendanceRecordModel> records;
  final int unsyncedCount;

  const SessionActive({
    required this.session,
    required this.records,
    this.unsyncedCount = 0,
  });

  @override
  List<Object?> get props => [session, records, unsyncedCount];
}

class SessionsLoaded extends AttendanceState {
  final List<AttendanceSessionModel> sessions;
  final int unsyncedCount;

  const SessionsLoaded({
    required this.sessions,
    this.unsyncedCount = 0,
  });

  @override
  List<Object?> get props => [sessions, unsyncedCount];
}

class SessionCompleted extends AttendanceState {}

// Record States
class AttendanceMarking extends AttendanceState {}

class AttendanceMarked extends AttendanceState {
  final AttendanceRecordModel record;

  const AttendanceMarked(this.record);

  @override
  List<Object?> get props => [record];
}

class AttendanceUpdated extends AttendanceState {}

class RecordsLoaded extends AttendanceState {
  final List<AttendanceRecordModel> records;

  const RecordsLoaded(this.records);

  @override
  List<Object?> get props => [records];
}

// Statistics States
class StatisticsLoading extends AttendanceState {}

class StatisticsLoaded extends AttendanceState {
  final Map<String, dynamic> statistics;

  const StatisticsLoaded(this.statistics);

  @override
  List<Object?> get props => [statistics];
}

// Sync States
class SyncInProgress extends AttendanceState {
  final int progress;

  const SyncInProgress(this.progress);

  @override
  List<Object?> get props => [progress];
}

class SyncCompleted extends AttendanceState {
  final sync_service.SyncResult result;

  const SyncCompleted(this.result);

  @override
  List<Object?> get props => [result];
}

class BulkSyncCompleted extends AttendanceState {
  final SyncResult result;

  const BulkSyncCompleted(this.result);

  @override
  List<Object?> get props => [result];
}

class SyncFailed extends AttendanceState {
  final String message;

  const SyncFailed(this.message);

  @override
  List<Object?> get props => [message];
}

// QR Scan States
class QRScanReady extends AttendanceState {}

class QRScanning extends AttendanceState {}

class QRScanned extends AttendanceState {
  final String studentId;

  const QRScanned(this.studentId);

  @override
  List<Object?> get props => [studentId];
}

// Error State
class AttendanceError extends AttendanceState {
  final String message;

  const AttendanceError(this.message);

  @override
  List<Object?> get props => [message];
}

// Offline Indicator
class OfflineMode extends AttendanceState {
  final int unsyncedCount;

  const OfflineMode(this.unsyncedCount);

  @override
  List<Object?> get props => [unsyncedCount];
}
