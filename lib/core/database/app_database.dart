import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// Attendance Sessions Table
class AttendanceSessions extends Table {
  TextColumn get sessionId => text()(); // Primary key
  TextColumn get teacherId => text()();
  TextColumn get teacherName => text().withDefault(const Constant('غير معروف'))();
  TextColumn get groupId => text()();
  TextColumn get groupName => text()();
  TextColumn get subject => text().withDefault(const Constant(''))();
  DateTimeColumn get sessionDate => dateTime()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  TextColumn get status => text()(); // active, completed, cancelled
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  IntColumn get totalStudents => integer().withDefault(const Constant(0))();
  IntColumn get presentCount => integer().withDefault(const Constant(0))();
  IntColumn get absentCount => integer().withDefault(const Constant(0))();
  IntColumn get lateCount => integer().withDefault(const Constant(0))();
  IntColumn get excusedCount => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {sessionId};
}

// Attendance Records Table
class AttendanceRecords extends Table {
  TextColumn get recordId => text()(); // Primary key
  TextColumn get sessionId => text()();
  TextColumn get teacherId => text()();
  TextColumn get teacherName => text().withDefault(const Constant('غير معروف'))();
  TextColumn get studentId => text()();
  TextColumn get studentName => text()();
  TextColumn get studentCode => text()();
  TextColumn get groupId => text()();
  TextColumn get groupName => text().withDefault(const Constant('غير معروف'))();
  TextColumn get subject => text().withDefault(const Constant(''))();
  TextColumn get status => text()(); // present, absent, late, excused
  DateTimeColumn get markedAt => dateTime()();
  DateTimeColumn get scannedAt => dateTime()();
  TextColumn get markedBy => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {recordId};
}

// Groups Cache Table
class GroupsCache extends Table {
  TextColumn get groupId => text()();
  TextColumn get name => text()();
  TextColumn get teacherId => text()();
  TextColumn get grade => text()();
  TextColumn get subject => text()();
  TextColumn get dayOfWeek => text()(); // "السبت", "الأحد", etc.
  TextColumn get time => text()();
  TextColumn get description => text().nullable()();
  IntColumn get studentCount => integer().withDefault(const Constant(0))();
  RealColumn get pricePerMonth => real().withDefault(const Constant(0.0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get cachedAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {groupId};
}

@DriftDatabase(tables: [AttendanceSessions, AttendanceRecords, GroupsCache])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 4; // Updated version for teacher name denormalization

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        
        // Create indexes for performance
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sessions_group_id ON attendance_sessions(group_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sessions_teacher_id ON attendance_sessions(teacher_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sessions_is_active ON attendance_sessions(is_active);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sessions_is_synced ON attendance_sessions(is_synced);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_records_session_id ON attendance_records(session_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_records_student_id ON attendance_records(student_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_records_is_synced ON attendance_records(is_synced);',
        );
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // Add new columns for version 2
          await m.addColumn(attendanceSessions, attendanceSessions.isActive);
          await m.addColumn(attendanceSessions, attendanceSessions.syncedAt);
          await m.addColumn(attendanceRecords, attendanceRecords.scannedAt);
          await m.addColumn(attendanceRecords, attendanceRecords.syncedAt);
          
          // Create indexes
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sessions_group_id ON attendance_sessions(group_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sessions_teacher_id ON attendance_sessions(teacher_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sessions_is_active ON attendance_sessions(is_active);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sessions_is_synced ON attendance_sessions(is_synced);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_records_session_id ON attendance_records(session_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_records_student_id ON attendance_records(student_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_records_is_synced ON attendance_records(is_synced);',
          );
          
          // Update existing records: set scannedAt = markedAt where null
          await customStatement(
            'UPDATE attendance_records SET scanned_at = marked_at WHERE scanned_at IS NULL;',
          );
        }
        
        if (from < 3) {
          // Add groups_cache table for version 3
          await m.createTable(groupsCache);
          
          // Create indexes for groups_cache
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_groups_teacher_id ON groups_cache(teacher_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_groups_day_of_week ON groups_cache(day_of_week);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_groups_is_active ON groups_cache(is_active);',
          );
        }
        
        if (from < 4) {
          // Add denormalized fields for version 4
          await m.addColumn(attendanceSessions, attendanceSessions.teacherName);
          await m.addColumn(attendanceRecords, attendanceRecords.teacherName);
          await m.addColumn(attendanceRecords, attendanceRecords.groupName);
          await m.addColumn(attendanceRecords, attendanceRecords.subject);
        }
      },
    );
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'mallawi_study.db'));
      return NativeDatabase(file);
    });
  }
  
  // ============ Helper Methods ============
  
  /// Get active session for a group (today only)
  Future<AttendanceSession?> getActiveSession(String groupId) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    
    return await (select(attendanceSessions)
          ..where((tbl) => tbl.groupId.equals(groupId))
          ..where((tbl) => tbl.isActive.equals(true))
          ..where((tbl) => tbl.sessionDate.isBiggerOrEqualValue(todayStart))
          ..where((tbl) => tbl.sessionDate.isSmallerThanValue(todayEnd))
          ..limit(1))
        .getSingleOrNull();
  }
  
  /// Get all unsynced sessions
  Future<List<AttendanceSession>> getUnsyncedSessions() async {
    return await (select(attendanceSessions)
          ..where((tbl) => tbl.isSynced.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)]))
        .get();
  }
  
  /// Get session records count
  Future<int> getSessionRecordsCount(String sessionId) async {
    final result = await (selectOnly(attendanceRecords)
          ..addColumns([attendanceRecords.recordId.count()])
          ..where(attendanceRecords.sessionId.equals(sessionId)))
        .getSingle();
    return result.read(attendanceRecords.recordId.count()) ?? 0;
  }
  
  /// Check if student already scanned in session
  Future<bool> isStudentScannedInSession(
    String sessionId,
    String studentId,
  ) async {
    final result = await (select(attendanceRecords)
          ..where((tbl) => tbl.sessionId.equals(sessionId))
          ..where((tbl) => tbl.studentId.equals(studentId))
          ..limit(1))
        .getSingleOrNull();
    return result != null;
  }
  
  /// Get recent attendances for a session
  Future<List<AttendanceRecord>> getRecentSessionAttendances(
    String sessionId,
    int limit,
  ) async {
    return await (select(attendanceRecords)
          ..where((tbl) => tbl.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.desc(t.scannedAt)])
          ..limit(limit))
        .get();
  }
  
  /// Get all synced sessions (for history)
  Future<List<AttendanceSession>> getSyncedSessionsForGroup(
    String groupId, {
    int limit = 50,
  }) async {
    return await (select(attendanceSessions)
          ..where((tbl) => tbl.groupId.equals(groupId))
          ..where((tbl) => tbl.isSynced.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)])
          ..limit(limit))
        .get();
  }
}
