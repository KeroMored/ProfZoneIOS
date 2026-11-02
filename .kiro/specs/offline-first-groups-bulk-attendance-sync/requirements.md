# Requirements Document

## Introduction

This feature enables teachers to view their daily sessions and take attendance completely offline using cached group data stored in SQLite. When internet connectivity is restored, teachers can bulk synchronize all unsynced attendance sessions with a single action. The system provides a visual badge indicating the number of unsynced sessions, ensuring teachers are always aware of pending synchronization tasks.

## Glossary

- **System**: The MallawiStudy mobile application
- **Teacher**: A user with teacher role who conducts sessions and records attendance
- **Group**: A class or section with associated students, scheduled for specific days
- **Session**: An attendance-taking event for a specific group on a specific date
- **SQLite_Cache**: The local Drift database used for offline data storage
- **Firestore**: The remote Firebase Firestore database used as the source of truth
- **Unsynced_Session**: An attendance session saved locally but not yet uploaded to Firestore
- **Sync_Badge**: A visual indicator showing the count of unsynced sessions
- **Today_Sessions**: Groups filtered to match the current day of the week
- **Groups_Cache_Table**: A new SQLite table storing cached group information
- **dayOfWeek**: The day of the week a group is scheduled (e.g., "السبت", "الأحد")

## Requirements

### Requirement 1: Groups Cache Storage

**User Story:** As a teacher, I want my groups data cached locally, so that I can view my sessions without requiring internet connectivity.

#### Acceptance Criteria

1. WHEN the System first fetches groups from Firestore, THE System SHALL store them in the Groups_Cache_Table
2. THE Groups_Cache_Table SHALL include fields: id, name, teacherId, grade, subject, dayOfWeek, time, description, studentCount, isActive, createdAt, updatedAt
3. WHEN the System has internet connectivity AND groups data exists in Firestore, THE System SHALL update the Groups_Cache_Table with the latest data
4. WHEN the System loads groups data, THE System SHALL prioritize loading from Groups_Cache_Table before attempting network requests

### Requirement 2: Auto-Sync Groups on Connectivity

**User Story:** As a teacher, I want my cached groups automatically updated when I'm online, so that I always have the latest information available offline.

#### Acceptance Criteria

1. WHEN the System detects internet connectivity AND the Teacher navigates to Today_Sessions, THE System SHALL fetch groups from Firestore
2. WHEN groups are successfully fetched from Firestore, THE System SHALL update the Groups_Cache_Table with the new data
3. IF the fetch from Firestore fails, THEN THE System SHALL continue using cached data without displaying errors
4. THE System SHALL perform auto-sync operations in the background without blocking the user interface

### Requirement 3: Today's Sessions Display (Offline-First)

**User Story:** As a teacher, I want to see my sessions scheduled for today, so that I know which groups I need to conduct.

#### Acceptance Criteria

1. WHEN the Teacher navigates to the "حصص اليوم" tab, THE System SHALL load groups from Groups_Cache_Table
2. THE System SHALL filter cached groups WHERE dayOfWeek equals the current day's name in Arabic
3. IF Groups_Cache_Table is empty AND the System has internet connectivity, THEN THE System SHALL fetch from Firestore and cache the results
4. IF Groups_Cache_Table is empty AND the System has no internet connectivity, THEN THE System SHALL display "لا توجد بيانات محلية" message
5. THE System SHALL display each session showing: group name, grade, subject, time, and student count

### Requirement 4: Bulk Sync Button with Badge

**User Story:** As a teacher, I want to see how many unsynced sessions I have, so that I know when I need to synchronize my data.

#### Acceptance Criteria

1. WHEN the Teacher views the "حصص اليوم" tab, THE System SHALL display a sync button in the AppBar
2. THE System SHALL query SQLite_Cache for unsynced sessions count using: `SELECT COUNT(*) FROM attendance_sessions WHERE isSynced = false`
3. WHEN the unsynced count is greater than zero, THE System SHALL display a Sync_Badge showing the count
4. WHEN the unsynced count is zero, THE System SHALL hide the Sync_Badge
5. THE System SHALL update the Sync_Badge count in real-time as sessions are created or synced

### Requirement 5: Bulk Sync Execution

**User Story:** As a teacher, I want to synchronize all my unsynced sessions with one action, so that I can efficiently upload multiple sessions when internet is available.

#### Acceptance Criteria

1. WHEN the Teacher taps the sync button, THE System SHALL query SQLite_Cache for all unsynced sessions: `SELECT * FROM attendance_sessions WHERE isSynced = false`
2. FOR each unsynced session, THE System SHALL upload the session document and all associated attendance records to Firestore
3. WHEN a session is successfully synced, THE System SHALL mark it as synced in SQLite_Cache by setting `isSynced = true`
4. WHEN a session is successfully synced, THE System SHALL increment the attendanceCount field in Firestore atomically using FieldValue.increment
5. THE System SHALL display a progress dialog showing: "جاري المزامنة... (X من Y)" where X is synced count and Y is total count
6. WHEN all sessions are synced successfully, THE System SHALL display a success message: "تم مزامنة جميع الحصص بنجاح"
7. IF any session fails to sync, THEN THE System SHALL keep it marked as unsynced and display an error: "فشلت مزامنة بعض الحصص. يرجى المحاولة مرة أخرى"

### Requirement 6: Offline Session Creation

**User Story:** As a teacher, I want to create attendance sessions while offline, so that I can continue my work without internet dependency.

#### Acceptance Criteria

1. WHEN the Teacher selects a group from Today_Sessions, THE System SHALL create a local session in SQLite_Cache with `isSynced = false`
2. THE System SHALL allow attendance recording for offline sessions using existing QR scanner functionality
3. WHEN attendance is recorded offline, THE System SHALL save records to SQLite_Cache with `isSynced = false`
4. THE System SHALL increment the unsynced sessions count after creating an offline session
5. THE Sync_Badge SHALL update to reflect the new unsynced session count

### Requirement 7: Partial Sync Handling

**User Story:** As a teacher, I want to know which sessions successfully synced when some fail, so that I understand my data status.

#### Acceptance Criteria

1. WHEN bulk sync encounters an error for a specific session, THE System SHALL continue attempting to sync remaining sessions
2. WHEN partial sync occurs, THE System SHALL update the Sync_Badge to show only remaining unsynced sessions
3. WHEN partial sync completes, THE System SHALL display: "تم مزامنة X من Y حصص. فشل مزامنة Z حصص"
4. THE System SHALL maintain `isSynced = false` for sessions that failed to sync

### Requirement 8: Empty State Handling

**User Story:** As a teacher, I want clear guidance when no data is available offline, so that I understand why I cannot see my sessions.

#### Acceptance Criteria

1. WHEN Groups_Cache_Table is empty AND the System is offline, THE System SHALL display an empty state with icon and message: "لا توجد بيانات محلية"
2. THE empty state SHALL include guidance text: "يرجى الاتصال بالإنترنت لتحميل البيانات"
3. WHEN the System detects connectivity after displaying empty state, THE System SHALL automatically attempt to load data from Firestore
4. IF Firestore returns no groups for the teacher, THEN THE System SHALL display: "لا توجد حصص مجدولة لهذا اليوم"

### Requirement 9: Sync Progress Feedback

**User Story:** As a teacher, I want to see sync progress, so that I know the system is working and how long to wait.

#### Acceptance Criteria

1. WHEN bulk sync starts, THE System SHALL display a non-dismissible progress dialog
2. THE progress dialog SHALL show current progress: "جاري المزامنة... (X من Y)"
3. THE System SHALL update progress after each session completes (success or failure)
4. WHEN sync completes, THE System SHALL dismiss the progress dialog automatically after 2 seconds
5. THE System SHALL provide a way to cancel ongoing sync operations with confirmation: "هل تريد إلغاء المزامنة؟"

### Requirement 10: Network State Awareness

**User Story:** As a teacher, I want to be notified when sync fails due to network issues, so that I know to retry when connectivity improves.

#### Acceptance Criteria

1. WHEN the Teacher taps sync button AND the System has no internet connectivity, THE System SHALL display: "لا يوجد اتصال بالإنترنت"
2. THE System SHALL not attempt sync operations when network connectivity is unavailable
3. WHEN connectivity is restored during app usage, THE System SHALL display a subtle notification: "تم الاتصال بالإنترنت"
4. THE System SHALL not automatically trigger sync when connectivity is restored (manual trigger only)

### Requirement 11: Data Consistency Validation

**User Story:** As a system administrator, I want to ensure attendance data integrity during sync, so that no data is lost or duplicated.

#### Acceptance Criteria

1. WHEN syncing a session to Firestore, THE System SHALL check if the session document already exists
2. IF the session document exists, THEN THE System SHALL use atomic increment for attendanceCount instead of overwriting
3. WHEN syncing attendance records, THE System SHALL check for duplicate recordIds before inserting
4. IF a record already exists in Firestore, THEN THE System SHALL skip insertion without throwing an error
5. THE System SHALL preserve the original timestamps (createdAt, markedAt, scannedAt) from SQLite_Cache when syncing

### Requirement 12: Parser and Pretty Printer for Groups Data

**User Story:** As a developer, I want robust parsing and serialization of group data, so that offline caching is reliable and maintainable.

#### Acceptance Criteria

1. THE Parser SHALL convert Firestore DocumentSnapshot to GroupModel objects with all required fields
2. WHEN parsing fails due to missing fields, THE Parser SHALL provide descriptive error messages indicating which fields are missing
3. THE Pretty_Printer SHALL format GroupModel objects into valid Firestore-compatible Map<String, dynamic> for storage
4. FOR ALL valid GroupModel objects, parsing the pretty-printed output SHALL produce an equivalent GroupModel object (round-trip property)
5. THE Parser SHALL handle optional fields (description, studentIds) gracefully by using default values when absent
