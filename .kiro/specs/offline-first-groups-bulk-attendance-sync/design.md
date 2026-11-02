# Design Document: Offline-First Groups and Bulk Attendance Sync

## Overview

This feature transforms the attendance workflow from network-dependent to offline-first by introducing a local groups cache and bulk synchronization capability. Teachers can view their daily sessions and record attendance completely offline using SQLite-cached group data. When connectivity is restored, a single-action bulk sync uploads all unsynced sessions with visual feedback through a badge indicator.

### Key Design Decisions

1. **Groups Cache Table**: New SQLite table stores complete group information locally, enabling offline session viewing
2. **Sync Badge**: Real-time visual indicator shows pending sync count in the AppBar, updating as sessions are created or synced
3. **Bulk Sync Strategy**: Single transaction uploads all unsynced sessions with atomic counter increments to prevent data inconsistencies
4. **Offline-First Loading**: Always load from cache first, then refresh from network in background when available
5. **Partial Sync Handling**: Failed syncs preserve unsynced state, allowing retry without data loss

### Success Criteria

- Teachers can view today's sessions without internet connectivity
- Groups cache automatically updates when online
- Sync badge accurately reflects unsynced session count
- Bulk sync operation completes within 5 seconds for up to 50 unsynced sessions
- No attendance data is lost or duplicated during sync operations

## Architecture

### System Components

```mermaid
graph TB
    UI[Groups List Screen<br/>Today Sessions Tab]
    Cubit[Groups Cubit]
    Repo[Groups Repository]
    Cache[Groups Local DataSource]
    Remote[Groups Remote DataSource]
    DB[(SQLite Groups<br/>Cache Table)]
    FS[(Firestore<br/>groups collection)]
    
    AttUI[Attendance QR Screen]
    AttCubit[Attendance Cubit]
    AttRepo[Attendance Repository]
    AttCache[Attendance Local DataSource]
    AttRemote[Attendance Remote DataSource]
    AttDB[(SQLite Attendance<br/>Tables)]
    AttFS[(Firestore<br/>attendance collections)]
    
    SyncService[Bulk Sync Service]
    Badge[Sync Badge Widget]
    
    UI --> Cubit
    Cubit --> Repo
    Repo --> Cache
    Repo --> Remote
    Cache --> DB
    Remote --> FS
    
    AttUI --> AttCubit
    AttCubit --> AttRepo
    AttRepo --> AttCache
    AttRepo --> AttRemote
    AttCache --> AttDB
    AttRemote --> AttFS
    
    UI --> Badge
    Badge --> AttRepo
    Badge -.->|unsynced count| AttDB
    
    UI --> SyncService
    SyncService --> AttRepo
    SyncService --> AttCache
    SyncService --> AttRemote
```

### Data Flow

#### 1. Groups Loading (Offline-First)
```mermaid
sequenceDiagram
    participant UI as Groups List Screen
    participant Cubit as Groups Cubit
    participant Repo as Groups Repository
    participant Cache as Local DataSource
    participant Remote as Remote DataSource
    participant DB as SQLite
    participant FS as Firestore
    
    UI->>Cubit: loadTodayGroups()
    Cubit->>Repo: getGroups(teacherId, dayOfWeek)
    
    Note over Repo: Offline-First Strategy
    
    Repo->>Cache: getCachedGroups(teacherId)
    Cache->>DB: SELECT * FROM groups_cache
    DB-->>Cache: cached groups
    Cache-->>Repo: List<GroupModel>
    Repo->>Cubit: Right(cachedGroups)
    Cubit->>UI: GroupsLoaded(groups)
    
    Note over Repo: Background Refresh
    
    alt Network Available
        Repo->>Remote: fetchGroups(teacherId)
        Remote->>FS: Query groups collection
        FS-->>Remote: DocumentSnapshots
        Remote-->>Repo: List<GroupModel>
        Repo->>Cache: updateCache(groups)
        Cache->>DB: INSERT OR REPLACE
        Repo->>Cubit: Right(freshGroups)
        Cubit->>UI: GroupsLoaded(groups)
    end
```

#### 2. Bulk Sync Execution
```mermaid
sequenceDiagram
    participant UI as Groups List Screen
    participant Service as Bulk Sync Service
    participant Repo as Attendance Repository
    participant Cache as Local DataSource
    participant Remote as Remote DataSource
    participant DB as SQLite
    participant FS as Firestore
    
    UI->>Service: bulkSync()
    Service->>Cache: getUnsyncedSessions()
    Cache->>DB: SELECT * WHERE isSynced = false
    DB-->>Cache: unsynced sessions
    Cache-->>Service: List<SessionModel>
    
    loop For Each Session
        Service->>Remote: syncSession(session, records)
        Remote->>FS: Batch Write (session + records)
        
        alt First Time Sync
            Remote->>FS: CREATE session doc
            Remote->>FS: SET attendanceCount = recordCount
        else Subsequent Sync
            Remote->>FS: UPDATE session doc
            Remote->>FS: INCREMENT attendanceCount by recordCount
        end
        
        Remote->>FS: CREATE record docs (skip duplicates)
        FS-->>Remote: Success
        
        Service->>Cache: markSessionSynced(sessionId)
        Cache->>DB: UPDATE SET isSynced = true
        
        Service->>UI: Progress(synced/total)
    end
    
    Service->>UI: SyncComplete(success_count, failed_count)
```

## Components and Interfaces

### 1. Groups Cache Table (SQLite)

**New Drift Table Definition:**

```dart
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
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  
  @override
  Set<Column> get primaryKey => {groupId};
}
```

**Indexes for Performance:**
```sql
CREATE INDEX IF NOT EXISTS idx_groups_teacher_id ON groups_cache(teacher_id);
CREATE INDEX IF NOT EXISTS idx_groups_day_of_week ON groups_cache(day_of_week);
CREATE INDEX IF NOT EXISTS idx_groups_is_active ON groups_cache(is_active);
```

### 2. Groups Local DataSource

**Interface:**

```dart
abstract class GroupsLocalDataSource {
  // Cache Management
  Future<void> cacheGroup(GroupModel group);
  Future<void> cacheGroups(List<GroupModel> groups);
  Future<void> updateCache(GroupModel group);
  Future<void> deleteCachedGroup(String groupId);
  Future<void> clearCache();
  
  // Queries
  Future<List<GroupModel>> getCachedGroups(String teacherId);
  Future<List<GroupModel>> getTodayGroups(String teacherId, String dayOfWeek);
  Future<GroupModel?> getCachedGroup(String groupId);
  Future<bool> hasCachedGroups(String teacherId);
  Future<DateTime?> getLastCacheUpdate(String teacherId);
}
```

**Key Methods:**

- `cacheGroups`: Bulk insert/replace groups using transaction for performance
- `getTodayGroups`: Filter cached groups by dayOfWeek matching current Arabic day name
- `hasCachedGroups`: Quick check for empty cache scenario

### 3. Groups Repository (Updated)

**New Methods:**

```dart
abstract class GroupsRepository {
  // Existing methods...
  
  // Offline-First Groups Loading
  Future<Either<Failure, List<GroupModel>>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  });
  
  Future<Either<Failure, void>> syncGroupsCache(String teacherId);
  Future<Either<Failure, bool>> hasCachedData(String teacherId);
}
```

**Implementation Strategy:**

```dart
@override
Future<Either<Failure, List<GroupModel>>> getTodayGroups({
  required String teacherId,
  required String dayOfWeek,
}) async {
  try {
    // 1. Load from cache (immediate response)
    final cachedGroups = await localDataSource.getTodayGroups(
      teacherId,
      dayOfWeek,
    );
    
    // 2. Return cached data immediately if available
    if (cachedGroups.isNotEmpty) {
      // Background refresh if connected
      if (await networkInfo.isConnected) {
        _refreshCacheInBackground(teacherId);
      }
      return Right(cachedGroups);
    }
    
    // 3. No cache - must fetch from network
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('لا توجد بيانات محلية. يرجى الاتصال بالإنترنت'));
    }
    
    final remoteGroups = await remoteDataSource.getGroups(
      teacherId: teacherId,
    );
    
    // 4. Cache fetched data
    await localDataSource.cacheGroups(remoteGroups);
    
    // 5. Filter by day
    final todayGroups = remoteGroups
        .where((g) => g.dayOfWeek == dayOfWeek)
        .toList();
    
    return Right(todayGroups);
  } catch (e) {
    return Left(CacheFailure(e.toString()));
  }
}

Future<void> _refreshCacheInBackground(String teacherId) async {
  try {
    final remoteGroups = await remoteDataSource.getGroups(
      teacherId: teacherId,
    );
    await localDataSource.cacheGroups(remoteGroups);
  } catch (e) {
    // Silent fail - cached data remains valid
  }
}
```

### 4. Sync Badge Widget

**Interface:**

```dart
class SyncBadgeWidget extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;
  
  const SyncBadgeWidget({
    required this.onPressed,
    this.isLoading = false,
  });
}
```

**Implementation:**

```dart
@override
Widget build(BuildContext context) {
  return BlocBuilder<AttendanceCubit, AttendanceState>(
    builder: (context, state) {
      final unsyncedCount = state.unsyncedCount;
      
      return Stack(
        children: [
          IconButton(
            icon: isLoading
                ? const CircularProgressIndicator(strokeWidth: 2)
                : const Icon(Icons.cloud_upload),
            onPressed: isLoading ? null : onPressed,
          ),
          if (unsyncedCount > 0 && !isLoading)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                constraints: const BoxConstraints(
                  minWidth: 20,
                  minHeight: 20,
                ),
                child: Text(
                  unsyncedCount > 99 ? '99+' : unsyncedCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      );
    },
  );
}
```

### 5. Bulk Sync Service

**Interface:**

```dart
class BulkSyncService {
  final AttendanceLocalDataSource localDataSource;
  final AttendanceRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  
  Future<SyncResult> syncAllSessions({
    required Function(int synced, int total) onProgress,
  });
}

class SyncResult {
  final int totalSessions;
  final int successCount;
  final int failedCount;
  final List<String> failedSessionIds;
  final Duration duration;
  
  bool get isComplete => failedCount == 0;
  bool get isPartial => successCount > 0 && failedCount > 0;
  bool get isFailed => successCount == 0 && failedCount > 0;
}
```

**Implementation:**

```dart
Future<SyncResult> syncAllSessions({
  required Function(int synced, int total) onProgress,
}) async {
  if (!await networkInfo.isConnected) {
    throw NetworkException('لا يوجد اتصال بالإنترنت');
  }
  
  final startTime = DateTime.now();
  final unsyncedSessions = await localDataSource.getUnsyncedSessions();
  final totalSessions = unsyncedSessions.length;
  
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
      
      // Mark as synced
      await localDataSource.markSessionSynced(session.id);
      
      successCount++;
      onProgress(successCount, totalSessions);
    } catch (e) {
      failedCount++;
      failedSessionIds.add(unsyncedSessions[i].id);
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
  final batch = FirebaseFirestore.instance.batch();
  
  final sessionRef = FirebaseFirestore.instance
      .collection('attendance_sessions')
      .doc(session.id);
  
  // Check if session exists
  final sessionDoc = await sessionRef.get();
  
  if (!sessionDoc.exists) {
    // First sync - create document with initial count
    batch.set(sessionRef, {
      ...session.toFirestore(),
      'attendanceCount': records.length,
    });
  } else {
    // Subsequent sync - atomic increment
    batch.update(sessionRef, {
      'attendanceCount': FieldValue.increment(records.length),
      'presentCount': FieldValue.increment(records.length),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
  
  // Sync records (skip duplicates)
  for (final record in records) {
    final recordRef = FirebaseFirestore.instance
        .collection('attendance_records')
        .doc(record.id);
    
    // Check for duplicate
    final recordDoc = await recordRef.get();
    if (!recordDoc.exists) {
      batch.set(recordRef, record.toFirestore());
    }
  }
  
  await batch.commit();
}
```

### 6. Attendance Cubit (Updated)

**New State Properties:**

```dart
class AttendanceState extends Equatable {
  final int unsyncedCount;
  final bool isSyncing;
  final SyncResult? lastSyncResult;
  // ... existing properties
  
  @override
  List<Object?> get props => [
    unsyncedCount,
    isSyncing,
    lastSyncResult,
    // ... existing props
  ];
}
```

**New Methods:**

```dart
Future<void> loadUnsyncedCount() async {
  final result = await repository.getUnsyncedCount();
  result.fold(
    (failure) => emit(state.copyWith(unsyncedCount: 0)),
    (count) => emit(state.copyWith(unsyncedCount: count)),
  );
}

Future<void> bulkSyncSessions() async {
  emit(state.copyWith(isSyncing: true));
  
  try {
    final result = await syncService.syncAllSessions(
      onProgress: (synced, total) {
        emit(state.copyWith(
          syncProgress: synced / total,
        ));
      },
    );
    
    emit(state.copyWith(
      isSyncing: false,
      lastSyncResult: result,
      unsyncedCount: result.failedCount,
    ));
  } catch (e) {
    emit(state.copyWith(
      isSyncing: false,
      error: e.toString(),
    ));
  }
}
```

## Data Models

### GroupCacheModel

**Purpose:** SQLite-optimized representation of GroupModel for caching

```dart
class GroupCacheModel extends Equatable {
  final String id;
  final String name;
  final String teacherId;
  final String grade;
  final String subject;
  final String dayOfWeek;
  final String time;
  final String? description;
  final int studentCount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  const GroupCacheModel({
    required this.id,
    required this.name,
    required this.teacherId,
    required this.grade,
    required this.subject,
    required this.dayOfWeek,
    required this.time,
    this.description,
    required this.studentCount,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  
  // Conversion from GroupModel
  factory GroupCacheModel.fromGroupModel(GroupModel group) {
    return GroupCacheModel(
      id: group.id,
      name: group.name,
      teacherId: group.teacherId,
      grade: group.grade,
      subject: group.subject,
      dayOfWeek: group.dayOfWeek,
      time: group.time,
      description: group.description,
      studentCount: group.studentIds.length,
      isActive: group.isActive,
      createdAt: group.createdAt,
      updatedAt: group.updatedAt,
    );
  }
  
  // Conversion to GroupModel
  GroupModel toGroupModel() {
    return GroupModel(
      id: id,
      name: name,
      teacherId: teacherId,
      grade: grade,
      subject: subject,
      dayOfWeek: dayOfWeek,
      time: time,
      description: description,
      studentIds: const [], // Not cached - loaded separately if needed
      isActive: isActive,
      isArchived: false,
      createdAt: createdAt,
      updatedAt: updatedAt,
      studentCount: studentCount,
      pricePerMonth: 0.0, // Not needed for attendance flow
      maxStudents: 30,
      totalStudents: studentCount,
      totalSessions: 0,
      attendanceRate: 0.0,
      homeworkCount: 0,
      totalRevenue: 0.0,
      homeworkCompletionRate: 0.0,
    );
  }
  
  @override
  List<Object?> get props => [
    id,
    name,
    teacherId,
    grade,
    subject,
    dayOfWeek,
    time,
    description,
    studentCount,
    isActive,
    updatedAt,
  ];
}
```

### SyncProgressState

```dart
class SyncProgressState extends Equatable {
  final int currentSession;
  final int totalSessions;
  final String? currentGroupName;
  final bool isCancelled;
  
  double get progress => totalSessions > 0 ? currentSession / totalSessions : 0.0;
  String get progressText => '$currentSession من $totalSessions';
  
  const SyncProgressState({
    required this.currentSession,
    required this.totalSessions,
    this.currentGroupName,
    this.isCancelled = false,
  });
  
  @override
  List<Object?> get props => [
    currentSession,
    totalSessions,
    currentGroupName,
    isCancelled,
  ];
}
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property Reflection Analysis

After analyzing all acceptance criteria, the following properties were identified and consolidated to eliminate redundancy:

**Consolidated Groups:**
- Properties 4.2 and 5.1 both test querying unsynced sessions → Combined into Property 1
- Properties 4.3, 4.5, 6.4, and 6.5 all test badge count updates → Combined into Property 2
- Properties 5.2, 5.3, and 5.4 all test sync operation correctness → Combined into Property 3
- Properties 5.7 and 7.4 both test failed sync state preservation → Combined into Property 4
- Properties 11.2, 11.3, and 11.4 all test idempotent sync operations → Combined into Property 6

### Property 1: Unsynced Sessions Query Accuracy

*For any* database state containing a mix of synced and unsynced attendance sessions, querying for unsynced sessions SHALL return all and only those sessions where `isSynced = false`, and the count SHALL match the number of returned sessions.

**Validates: Requirements 4.2, 5.1**

### Property 2: Sync Badge Reactive Accuracy

*For any* operation that creates an attendance session or changes session sync status, the sync badge count SHALL immediately update to reflect the current number of unsynced sessions in the database.

**Validates: Requirements 4.3, 4.5, 6.4, 6.5, 7.2**

### Property 3: Session Sync Completeness

*For any* unsynced session with associated attendance records, when successfully synced to Firestore, the system SHALL upload both the session document and all associated records, mark the session as synced locally (`isSynced = true`), and atomically increment the Firestore `attendanceCount` field by the number of records.

**Validates: Requirements 5.2, 5.3, 5.4**

### Property 4: Failed Sync State Preservation

*For any* session that fails to sync to Firestore, the system SHALL preserve its local state with `isSynced = false`, allowing the session to be retried in subsequent sync operations without data loss.

**Validates: Requirements 5.7, 7.4**

### Property 5: Sync Progress Accuracy

*For any* bulk sync operation syncing N sessions, the progress display SHALL show "X من Y" where X starts at 0, increments by 1 after each session sync attempt (success or failure), and Y equals N throughout the operation.

**Validates: Requirements 5.5, 9.2, 9.3**

### Property 6: Idempotent Sync Operations

*For any* session that has been partially or fully synced to Firestore, re-syncing SHALL use atomic increment for `attendanceCount`, skip already-existing attendance records without error, and preserve original timestamps from SQLite.

**Validates: Requirements 11.1, 11.2, 11.3, 11.4, 11.5**

### Property 7: Partial Sync Resilience

*For any* bulk sync operation where some sessions fail and others succeed, the system SHALL continue attempting all remaining sessions, mark only successful sessions as synced, and accurately report the count of successfully synced and failed sessions.

**Validates: Requirements 7.1, 7.2**

### Property 8: Offline Session Creation

*For any* group selected from today's sessions while offline, the system SHALL create a local attendance session in SQLite with `isSynced = false`, and SHALL save all subsequently recorded attendance for that session with `isSynced = false`.

**Validates: Requirements 6.1, 6.3**

### Property 9: Day-Based Group Filtering

*For any* cached group collection and any Arabic day name ("السبت", "الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة"), filtering by `dayOfWeek` SHALL return all and only those groups where the `dayOfWeek` field exactly matches the specified day name.

**Validates: Requirements 3.2**

### Property 10: Session Display Completeness

*For any* group being displayed in the today's sessions list, the rendered UI SHALL include all required fields: group name, grade, subject, time, and student count.

**Validates: Requirements 3.5**

### Property 11: GroupModel Serialization Round-Trip

*For any* valid GroupModel object, serializing it to a Firestore-compatible Map and then parsing that Map back to a GroupModel SHALL produce an equivalent object with all field values preserved.

**Validates: Requirements 12.4**

### Property 12: Parser Error Descriptiveness

*For any* Firestore DocumentSnapshot missing required fields, the parser SHALL throw an error with a message that explicitly identifies which fields are missing.

**Validates: Requirements 12.2**

### Property 13: Optional Field Handling

*For any* Firestore DocumentSnapshot with missing optional fields (description, studentIds), the parser SHALL successfully create a GroupModel using appropriate default values (null for description, empty list for studentIds) without throwing an error.

**Validates: Requirements 12.5**

## Error Handling

### Network Errors

**Strategy:** Graceful degradation with cached data

```dart
class GroupsRepositoryImpl {
  Future<Either<Failure, List<GroupModel>>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  }) async {
    try {
      // Always try cache first
      final cachedGroups = await localDataSource.getTodayGroups(
        teacherId,
        dayOfWeek,
      );
      
      if (cachedGroups.isNotEmpty) {
        // Return cached data immediately
        // Background refresh will fail silently if offline
        _refreshCacheInBackground(teacherId);
        return Right(cachedGroups);
      }
      
      // No cache - check network
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure(
          'لا توجد بيانات محلية. يرجى الاتصال بالإنترنت لتحميل البيانات',
        ));
      }
      
      // Fetch from network
      final remoteGroups = await remoteDataSource.getGroups(
        teacherId: teacherId,
      );
      
      await localDataSource.cacheGroups(remoteGroups);
      
      final todayGroups = remoteGroups
          .where((g) => g.dayOfWeek == dayOfWeek)
          .toList();
      
      return Right(todayGroups);
    } on SocketException {
      return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
    } on TimeoutException {
      return const Left(NetworkFailure('انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى'));
    } catch (e) {
      return Left(CacheFailure('خطأ في تحميل البيانات: ${e.toString()}'));
    }
  }
}
```

### Sync Errors

**Strategy:** Continue-on-error with detailed failure reporting

```dart
class BulkSyncService {
  Future<SyncResult> syncAllSessions({
    required Function(int synced, int total) onProgress,
  }) async {
    final unsyncedSessions = await localDataSource.getUnsyncedSessions();
    final totalSessions = unsyncedSessions.length;
    
    int successCount = 0;
    final failedSessions = <String, String>{};  // sessionId -> error message
    
    for (int i = 0; i < unsyncedSessions.length; i++) {
      try {
        final session = unsyncedSessions[i];
        final records = await localDataSource.getSessionRecords(session.id);
        
        await _syncSessionToFirestore(session, records);
        await localDataSource.markSessionSynced(session.id);
        
        successCount++;
      } on FirebaseException catch (e) {
        failedSessions[unsyncedSessions[i].id] = 
            'خطأ في Firebase: ${e.message}';
      } on SocketException {
        failedSessions[unsyncedSessions[i].id] = 
            'انقطع الاتصال بالإنترنت';
      } catch (e) {
        failedSessions[unsyncedSessions[i].id] = 
            'خطأ غير متوقع: ${e.toString()}';
      } finally {
        onProgress(i + 1, totalSessions);
      }
    }
    
    return SyncResult(
      totalSessions: totalSessions,
      successCount: successCount,
      failedCount: failedSessions.length,
      failedSessionIds: failedSessions.keys.toList(),
      errorMessages: failedSessions,
      duration: DateTime.now().difference(startTime),
    );
  }
}
```

### Parse Errors

**Strategy:** Descriptive errors with field-level validation

```dart
class GroupModelParser {
  static GroupModel fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    
    if (data == null) {
      throw ParseException('Document data is null for group ${doc.id}');
    }
    
    final missingFields = <String>[];
    
    // Required field validation
    if (!data.containsKey('name') || data['name'] == null) {
      missingFields.add('name');
    }
    if (!data.containsKey('teacherId') || data['teacherId'] == null) {
      missingFields.add('teacherId');
    }
    if (!data.containsKey('grade') || data['grade'] == null) {
      missingFields.add('grade');
    }
    if (!data.containsKey('subject') || data['subject'] == null) {
      missingFields.add('subject');
    }
    if (!data.containsKey('dayOfWeek') || data['dayOfWeek'] == null) {
      missingFields.add('dayOfWeek');
    }
    if (!data.containsKey('time') || data['time'] == null) {
      missingFields.add('time');
    }
    
    if (missingFields.isNotEmpty) {
      throw ParseException(
        'Missing required fields for group ${doc.id}: ${missingFields.join(", ")}',
      );
    }
    
    return GroupModel(
      id: doc.id,
      name: data['name'] as String,
      teacherId: data['teacherId'] as String,
      grade: data['grade'] as String,
      subject: data['subject'] as String,
      dayOfWeek: data['dayOfWeek'] as String,
      time: data['time'] as String,
      description: data['description'] as String?,  // Optional
      studentIds: data['studentIds'] != null
          ? List<String>.from(data['studentIds'])
          : [],  // Optional with default
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      // ... other fields with safe defaults
    );
  }
}

class ParseException implements Exception {
  final String message;
  ParseException(this.message);
  
  @override
  String toString() => 'ParseException: $message';
}
```

### Cache Errors

**Strategy:** Fallback to network with logged warnings

```dart
class GroupsLocalDataSourceImpl {
  Future<List<GroupModel>> getTodayGroups(
    String teacherId,
    String dayOfWeek,
  ) async {
    try {
      final results = await (db.select(db.groupsCache)
            ..where((tbl) => tbl.teacherId.equals(teacherId))
            ..where((tbl) => tbl.dayOfWeek.equals(dayOfWeek))
            ..where((tbl) => tbl.isActive.equals(true)))
          .get();
      
      return results.map((row) => _rowToGroupModel(row)).toList();
    } on SqliteException catch (e) {
      // Log the error but don't crash
      debugPrint('SQLite error reading groups cache: ${e.message}');
      
      // Return empty list - repository will fallback to network
      return [];
    } catch (e) {
      debugPrint('Unexpected cache error: ${e.toString()}');
      return [];
    }
  }
  
  Future<void> cacheGroups(List<GroupModel> groups) async {
    try {
      await db.transaction(() async {
        for (final group in groups) {
          await db.into(db.groupsCache).insert(
                _groupToCompanion(group),
                mode: InsertMode.insertOrReplace,
              );
        }
      });
    } on SqliteException catch (e) {
      // Log but don't crash - app can still work with network-only data
      debugPrint('Failed to cache groups: ${e.message}');
      // Could emit event to show user warning: "تنبيه: لم يتم حفظ البيانات محلياً"
    }
  }
}
```

## Testing Strategy

### Overview

This feature requires a dual testing approach combining **unit tests** for specific scenarios and **property-based tests** for comprehensive coverage of data transformations and state management.

### Property-Based Testing

**Library:** Use `faker` for data generation and standard Dart test framework with custom property test helpers.

**Configuration:**
- Minimum 100 iterations per property test
- Each test tagged with: `Feature: offline-first-groups-bulk-attendance-sync, Property {N}: {description}`
- Random seed logged for reproducibility

**Property Test Implementation:**

```dart
// Example property test for Property 1: Unsynced Sessions Query Accuracy
void main() {
  group('Property Tests - Offline-First Groups', () {
    test(
      'Property 1: Unsynced sessions query returns accurate count and items',
      () async {
        // Feature: offline-first-groups-bulk-attendance-sync
        // Property 1: Unsynced Sessions Query Accuracy
        
        await propertyTest(
          iterations: 100,
          generator: () => generateMixedSessionDatabase(),
          test: (dbState) async {
            // Setup: Create database with mixed synced/unsynced sessions
            final db = await setupTestDatabase();
            await populateDatabase(db, dbState);
            
            final dataSource = AttendanceLocalDataSourceImpl(db: db);
            
            // Action: Query unsynced sessions
            final unsyncedSessions = await dataSource.getUnsyncedSessions();
            final unsyncedCount = await dataSource.getUnsyncedCount();
            
            // Assertion: Count matches list length
            expect(unsyncedCount, equals(unsyncedSessions.length));
            
            // Assertion: All returned sessions have isSynced = false
            expect(
              unsyncedSessions.every((s) => !s.isSynced),
              isTrue,
              reason: 'All returned sessions should have isSynced = false',
            );
            
            // Assertion: Count matches expected from database state
            final expectedCount = dbState.sessions
                .where((s) => !s.isSynced)
                .length;
            expect(unsyncedCount, equals(expectedCount));
            
            await db.close();
          },
        );
      },
      timeout: const Timeout(Duration(seconds: 120)),
    );
  });
}

// Generator for mixed database states
DatabaseState generateMixedSessionDatabase() {
  final random = Random();
  final numSessions = random.nextInt(50) + 10;  // 10-60 sessions
  
  final sessions = List.generate(numSessions, (i) {
    return AttendanceSessionModel(
      id: 'session_$i',
      teacherId: 'teacher_${random.nextInt(5)}',
      groupId: 'group_${random.nextInt(10)}',
      groupName: faker.lorem.words(3).join(' '),
      subject: faker.lorem.word(),
      sessionDate: DateTime.now().subtract(Duration(days: random.nextInt(30))),
      startTime: DateTime.now(),
      isSynced: random.nextBool(),  // Random sync status
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  });
  
  return DatabaseState(sessions: sessions);
}
```

### Unit Tests

**Focus Areas:**

1. **Specific UI Scenarios:**
   - Empty state display when cache is empty and offline
   - Sync button visibility and badge display
   - Progress dialog behavior and auto-dismiss
   - Error message display for specific conditions

2. **Integration Points:**
   - Firestore fetch triggering cache update
   - QR scanner integration with offline sessions
   - Network state detection triggering UI updates

3. **Edge Cases:**
   - Zero unsynced sessions (badge hidden)
   - Empty Firestore response (specific message)
   - Connectivity loss during sync operation
   - Sync cancellation

**Example Unit Tests:**

```dart
void main() {
  group('Groups Cache - Unit Tests', () {
    late MockGroupsRepository mockRepo;
    late GroupsCubit cubit;
    
    setUp(() {
      mockRepo = MockGroupsRepository();
      cubit = GroupsCubit(repository: mockRepo);
    });
    
    test('Empty cache + offline shows correct error message', () async {
      // Validates: Requirement 3.4
      when(() => mockRepo.hasCachedData(any()))
          .thenAnswer((_) async => Right(false));
      when(() => mockRepo.getTodayGroups(
            teacherId: any(named: 'teacherId'),
            dayOfWeek: any(named: 'dayOfWeek'),
          )).thenAnswer((_) async => const Left(
            NetworkFailure('لا توجد بيانات محلية. يرجى الاتصال بالإنترنت'),
          ));
      
      await cubit.loadTodayGroups(
        teacherId: 'teacher1',
        dayOfWeek: 'السبت',
      );
      
      expect(cubit.state, isA<GroupsError>());
      expect(
        (cubit.state as GroupsError).message,
        contains('لا توجد بيانات محلية'),
      );
    });
    
    test('Sync badge hidden when unsynced count is zero', () async {
      // Validates: Requirement 4.4
      final widget = MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              SyncBadgeWidget(
                onPressed: () {},
                unsyncedCount: 0,
              ),
            ],
          ),
        ),
      );
      
      await tester.pumpWidget(widget);
      
      // Badge container should not be visible
      expect(
        find.descendant(
          of: find.byType(SyncBadgeWidget),
          matching: find.byType(Container).first,
        ),
        findsNothing,
      );
    });
  });
}
```

### Integration Tests

**Scenarios:**

1. **End-to-End Offline Workflow:**
   - Load app with cached groups
   - Select group and create session offline
   - Record attendance via QR scanner
   - Go online and bulk sync
   - Verify all data appears in Firestore

2. **Network Transition Scenarios:**
   - Start offline, go online mid-session
   - Start sync, lose connectivity mid-operation
   - Cache auto-refresh on navigation

3. **Concurrent Operations:**
   - Multiple teachers syncing simultaneously
   - Recording attendance while sync is in progress

### Test Data Generators

**Arabic Day Names Generator:**
```dart
String randomArabicDay() {
  final days = [
    'السبت',
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];
  return days[Random().nextInt(days.length)];
}
```

**Group Generator:**
```dart
GroupModel generateRandomGroup({String? teacherId, String? dayOfWeek}) {
  return GroupModel(
    id: uuid.v4(),
    name: faker.lorem.words(3).join(' '),
    teacherId: teacherId ?? 'teacher_${Random().nextInt(10)}',
    grade: faker.randomGenerator.element(['الأول الإعدادي', 'الثاني الإعدادي', 'الثالث الإعدادي']),
    subject: faker.randomGenerator.element(['رياضيات', 'علوم', 'لغة عربية']),
    dayOfWeek: dayOfWeek ?? randomArabicDay(),
    time: '${Random().nextInt(12) + 1}:${Random().nextInt(60).toString().padLeft(2, '0')} ${Random().nextBool() ? 'ص' : 'م'}',
    description: faker.lorem.sentence(),
    studentIds: List.generate(
      Random().nextInt(30) + 10,
      (_) => 'student_${uuid.v4()}',
    ),
    isActive: Random().nextDouble() > 0.1,  // 90% active
    createdAt: DateTime.now().subtract(Duration(days: Random().nextInt(365))),
    updatedAt: DateTime.now(),
    pricePerMonth: (Random().nextInt(200) + 100).toDouble(),
    maxStudents: 30,
    studentCount: Random().nextInt(30) + 10,
  );
}
```

**Session with Records Generator:**
```dart
(AttendanceSessionModel, List<AttendanceRecordModel>) generateSessionWithRecords({
  bool synced = false,
  int recordCount = 20,
}) {
  final sessionId = uuid.v4();
  final groupId = 'group_${uuid.v4()}';
  final teacherId = 'teacher_${uuid.v4()}';
  
  final session = AttendanceSessionModel(
    id: sessionId,
    teacherId: teacherId,
    groupId: groupId,
    groupName: faker.lorem.words(3).join(' '),
    subject: faker.randomGenerator.element(['رياضيات', 'علوم', 'لغة عربية']),
    sessionDate: DateTime.now(),
    startTime: DateTime.now(),
    status: SessionStatus.active,
    presentCount: recordCount,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
  
  final records = List.generate(recordCount, (i) {
    return AttendanceRecordModel(
      id: '${sessionId}_student_$i',
      sessionId: sessionId,
      teacherId: teacherId,
      studentId: 'student_$i',
      studentName: faker.person.name(),
      studentCode: 'CODE${Random().nextInt(9999).toString().padLeft(4, '0')}',
      groupId: groupId,
      status: AttendanceStatus.present,
      markedAt: DateTime.now(),
      scannedAt: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  });
  
  return (session, records);
}
```

### Performance Tests

**Bulk Sync Performance:**
- Target: Sync 50 sessions in < 5 seconds
- Measure: End-to-end time from button press to completion
- Monitor: Network request batching efficiency

**Cache Query Performance:**
- Target: Load today's groups in < 100ms
- Measure: Time from query start to data return
- Monitor: Index effectiveness

**UI Responsiveness:**
- Target: Badge update in < 50ms after session creation
- Measure: Time from local save to UI refresh
- Monitor: State propagation latency

## Migration Strategy

### Database Migration

**Add Groups Cache Table (Schema Version 3):**

```dart
@override
int get schemaVersion => 3;

@override
MigrationStrategy get migration {
  return MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 3) {
        // Add groups cache table
        await m.createTable(groupsCache);
        
        // Create indexes for performance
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
    },
  );
}
```

### Deployment Steps

1. **Phase 1: Deploy Backend Changes**
   - Add `attendanceCount` field to attendance_sessions collection schema
   - Deploy Firestore indexes for optimized queries
   - Test atomic increment operations in staging

2. **Phase 2: Deploy Mobile App Update**
   - Release app update with groups cache table
   - Users upgrade incrementally
   - Old versions continue working (no breaking changes)

3. **Phase 3: Monitor and Optimize**
   - Monitor sync success rates
   - Track cache hit rates
   - Optimize sync batch sizes if needed

### Rollback Plan

If critical issues are discovered:
1. Disable bulk sync UI (hide sync button via feature flag)
2. Fall back to individual session sync on network availability
3. Keep groups cache functional (read-only mode)
4. Deploy hotfix within 24 hours

## Open Questions

1. **Cache Expiration:** Should cached groups expire after N days? Current design: no expiration, refresh on connectivity.
   - **Decision:** Implement 7-day soft expiration with background refresh prompt

2. **Sync Conflict Resolution:** If a session is modified on another device before sync, which version wins?
   - **Decision:** Last-write-wins with server timestamp as authority

3. **Batch Size Limits:** Should we limit bulk sync to N sessions per operation to prevent timeouts?
   - **Decision:** No hard limit initially; monitor performance and add chunking if needed

4. **Partial Cache Updates:** When one group changes, should we invalidate entire cache or update incrementally?
   - **Decision:** Incremental update for single group changes; full refresh on navigation

5. **Sync Retry Strategy:** Should failed syncs auto-retry or require manual trigger?
   - **Decision:** Manual trigger only; show persistent notification for unsynced data
