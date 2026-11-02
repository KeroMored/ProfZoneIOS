# Implementation Plan: Offline-First Groups and Bulk Attendance Sync

## Overview

This implementation transforms the attendance workflow from network-dependent to offline-first by introducing a local groups cache table and bulk synchronization capability. The plan follows an incremental approach, building from database schema through data layer to UI integration, with testing tasks integrated at each stage.

## Tasks

- [~] 1. Add Groups Cache Table to Database Schema
  - Update `lib/core/database/app_database.dart` to add the `GroupsCache` table
  - Include fields: groupId, name, teacherId, grade, subject, dayOfWeek, time, description, studentCount, isActive, createdAt, updatedAt
  - Add indexes for: teacherId, dayOfWeek, isActive
  - Increment schema version to 3 and add migration logic
  - _Requirements: 1.2_

- [ ]* 1.1 Write property test for Groups Cache Table
  - **Property 11: GroupModel Serialization Round-Trip**
  - **Validates: Requirements 12.4**

- [~] 2. Implement Groups Local DataSource
  - [~] 2.1 Create groups local datasource interface and implementation
    - Create `lib/features/groups/data/datasources/groups_local_datasource.dart`
    - Implement methods: `cacheGroup`, `cacheGroups`, `updateCache`, `deleteCachedGroup`, `clearCache`
    - Implement queries: `getCachedGroups`, `getTodayGroups`, `getCachedGroup`, `hasCachedGroups`, `getLastCacheUpdate`
    - Use Drift for SQLite operations with transactions for bulk inserts
    - _Requirements: 1.1, 1.4, 3.1_

  - [ ]* 2.2 Write property test for day-based group filtering
    - **Property 9: Day-Based Group Filtering**
    - **Validates: Requirements 3.2**

  - [~] 2.3 Create GroupCacheModel data model
    - Create `lib/features/groups/data/models/group_cache_model.dart`
    - Add conversion methods: `fromGroupModel` and `toGroupModel`
    - Include serialization for SQLite storage
    - _Requirements: 1.2_

  - [ ]* 2.4 Write unit tests for GroupCacheModel conversions
    - Test conversion from GroupModel to GroupCacheModel
    - Test conversion from GroupCacheModel to GroupModel
    - Test handling of optional fields (description, studentIds)
    - _Requirements: 1.2, 12.5_

- [~] 3. Update Groups Repository for Offline-First Loading
  - [~] 3.1 Add new methods to GroupsRepository interface
    - Update `lib/features/groups/data/repositories/groups_repository_impl.dart`
    - Add methods: `getTodayGroups`, `syncGroupsCache`, `hasCachedData`
    - Implement offline-first loading strategy (cache first, then background refresh)
    - _Requirements: 2.1, 2.2, 2.3, 3.3, 3.4_

  - [ ]* 3.2 Write unit tests for offline-first loading strategy
    - Test cache-first behavior when cache is available
    - Test background refresh on network connectivity
    - Test fallback to network when cache is empty
    - Test error handling when both cache and network fail
    - _Requirements: 2.3, 3.3, 3.4_

- [~] 4. Implement Parser and Pretty Printer for GroupModel
  - [~] 4.1 Create GroupModel parser with validation
    - Update or create parser in groups domain/data layer
    - Implement `fromFirestore` method with field validation
    - Add descriptive error messages for missing required fields
    - Handle optional fields (description, studentIds) with defaults
    - _Requirements: 12.1, 12.2, 12.5_

  - [ ]* 4.2 Write property test for parser error messages
    - **Property 12: Parser Error Descriptiveness**
    - **Validates: Requirements 12.2**

  - [ ]* 4.3 Write property test for optional field handling
    - **Property 13: Optional Field Handling**
    - **Validates: Requirements 12.5**

  - [~] 4.4 Create GroupModel pretty printer
    - Implement `toFirestore` method for serialization
    - Ensure Firestore-compatible Map<String, dynamic> output
    - _Requirements: 12.3_

- [~] 5. Update Dependency Injection
  - Update `lib/core/di/injection.dart` to register new dependencies
  - Add GroupsLocalDataSource implementation
  - Update GroupsRepository to inject local datasource
  - _Requirements: All_

- [~] 6. Checkpoint - Verify Database and Data Layer
  - Ensure all database migrations run successfully
  - Verify groups cache table is created with correct schema
  - Test local datasource operations manually or with integration tests
  - Ask the user if questions arise

- [~] 7. Implement Bulk Sync Service
  - [~] 7.1 Create BulkSyncService class
    - Create `lib/features/attendance/data/services/bulk_sync_service.dart`
    - Implement `syncAllSessions` method with progress callback
    - Return `SyncResult` with success/failure counts and failed session IDs
    - _Requirements: 5.1, 5.2, 5.3, 5.5, 5.6, 5.7_

  - [ ]* 7.2 Write property test for session sync completeness
    - **Property 3: Session Sync Completeness**
    - **Validates: Requirements 5.2, 5.3, 5.4**

  - [ ]* 7.3 Write property test for failed sync state preservation
    - **Property 4: Failed Sync State Preservation**
    - **Validates: Requirements 5.7, 7.4**

  - [ ]* 7.4 Write property test for partial sync resilience
    - **Property 7: Partial Sync Resilience**
    - **Validates: Requirements 7.1, 7.2**

  - [~] 7.2 Implement _syncSessionToFirestore method
    - Check if session document exists in Firestore
    - Use batch writes for session + records
    - Implement atomic increment for attendanceCount on existing sessions
    - Skip duplicate records without error
    - Preserve original timestamps from SQLite
    - _Requirements: 5.2, 5.4, 11.1, 11.2, 11.3, 11.4, 11.5_

  - [ ]* 7.5 Write property test for idempotent sync operations
    - **Property 6: Idempotent Sync Operations**
    - **Validates: Requirements 11.1, 11.2, 11.3, 11.4, 11.5**

  - [~] 7.3 Create SyncResult model
    - Create model in `lib/features/attendance/data/models/sync_result.dart`
    - Include: totalSessions, successCount, failedCount, failedSessionIds, duration
    - Add helper getters: isComplete, isPartial, isFailed
    - _Requirements: 5.6, 5.7, 7.3_

- [~] 8. Update Attendance Local DataSource for Unsynced Count
  - Update `lib/features/attendance/data/datasources/attendance_local_datasource.dart`
  - Modify `getUnsyncedCount` to return only session count (not records)
  - Add method to get unsynced sessions count separately if needed
  - _Requirements: 4.2, 5.1_

- [ ]* 8.1 Write property test for unsynced sessions query
  - **Property 1: Unsynced Sessions Query Accuracy**
  - **Validates: Requirements 4.2, 5.1**

- [~] 9. Update Attendance Cubit for Sync Badge
  - [~] 9.1 Add sync-related state properties
    - Update `lib/features/attendance/presentation/cubit/attendance_state.dart`
    - Add: unsyncedCount, isSyncing, lastSyncResult, syncProgress
    - Update Equatable props list
    - _Requirements: 4.3, 4.4, 4.5_

  - [~] 9.2 Implement sync-related cubit methods
    - Add `loadUnsyncedCount()` method
    - Add `bulkSyncSessions()` method with progress tracking
    - Emit appropriate states during sync lifecycle
    - Handle network errors and display appropriate messages
    - _Requirements: 5.5, 5.6, 9.1, 9.2, 9.3, 10.1, 10.2_

  - [ ]* 9.3 Write property test for sync badge reactive accuracy
    - **Property 2: Sync Badge Reactive Accuracy**
    - **Validates: Requirements 4.3, 4.5, 6.4, 6.5, 7.2**

  - [ ]* 9.4 Write property test for sync progress accuracy
    - **Property 5: Sync Progress Accuracy**
    - **Validates: Requirements 5.5, 9.2, 9.3**

- [~] 10. Create Sync Badge Widget
  - Create `lib/features/attendance/presentation/widgets/sync_badge_widget.dart`
  - Use BlocBuilder to listen to unsyncedCount from AttendanceCubit
  - Display badge with count when unsyncedCount > 0
  - Show loading indicator during sync operation
  - Handle tap to trigger bulk sync
  - _Requirements: 4.1, 4.3, 4.4_

- [ ]* 10.1 Write property test for session display completeness
  - **Property 10: Session Display Completeness**
  - **Validates: Requirements 3.5**

- [~] 11. Update Groups Cubit for Today's Sessions
  - [~] 11.1 Add method to load today's sessions
    - Update `lib/features/groups/presentation/cubit/groups_cubit.dart`
    - Add `loadTodayGroups()` method calling repository's `getTodayGroups`
    - Pass current Arabic day name ("السبت", "الأحد", etc.)
    - Handle loading, success, and error states
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5_

  - [~] 11.2 Add auto-sync on navigation to Today Sessions tab
    - Trigger background refresh when online
    - Silent fail if network fetch fails (cached data remains valid)
    - _Requirements: 2.1, 2.2, 2.4_

  - [ ]* 11.3 Write unit tests for today's sessions loading
    - Test offline loading from cache
    - Test empty cache with network available
    - Test empty cache with no network (error case)
    - Test background refresh behavior
    - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [~] 12. Update Groups List Screen UI
  - [~] 12.1 Add "حصص اليوم" tab to groups list screen
    - Update `lib/features/groups/presentation/screens/groups_list_screen.dart`
    - Add tab for today's sessions alongside existing groups view
    - Display groups filtered by current day of week
    - _Requirements: 3.1, 3.5_

  - [~] 12.2 Integrate Sync Badge Widget in AppBar
    - Add SyncBadgeWidget to AppBar
    - Connect onPressed to trigger bulkSyncSessions in AttendanceCubit
    - Pass isSyncing state to show loading indicator
    - _Requirements: 4.1, 4.3, 4.4_

  - [~] 12.3 Add empty state for offline with no cache
    - Display empty state when cache is empty and offline
    - Show icon and message: "لا توجد بيانات محلية"
    - Add guidance text: "يرجى الاتصال بالإنترنت لتحميل البيانات"
    - _Requirements: 8.1, 8.2, 8.3_

  - [~] 12.4 Add empty state for no groups today
    - Display when cache/network returns no groups for current day
    - Show message: "لا توجد حصص مجدولة لهذا اليوم"
    - _Requirements: 8.4_

- [~] 13. Implement Sync Progress Dialog
  - Create `lib/features/attendance/presentation/widgets/sync_progress_dialog.dart`
  - Display progress text: "جاري المزامنة... (X من Y)"
  - Update progress in real-time as sync progresses
  - Auto-dismiss after 2 seconds on completion
  - Show success/partial success/error message based on SyncResult
  - _Requirements: 5.5, 5.6, 5.7, 7.3, 9.1, 9.2, 9.3, 9.4_

- [ ]* 13.1 Write integration test for sync progress dialog
  - Test dialog displays correct progress text
  - Test dialog auto-dismisses on completion
  - Test dialog shows appropriate success/error messages
  - _Requirements: 9.1, 9.2, 9.3, 9.4_

- [~] 14. Update Attendance QR Scanner for Offline Sessions
  - Update `lib/features/attendance/presentation/screens/attendance_qr_scanner_screen.dart`
  - Ensure offline sessions created with `isSynced = false`
  - Verify attendance records saved with `isSynced = false`
  - Update unsynced count after recording attendance
  - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5_

- [ ]* 14.1 Write property test for offline session creation
  - **Property 8: Offline Session Creation**
  - **Validates: Requirements 6.1, 6.3**

- [~] 15. Implement Network State Awareness
  - [~] 15.1 Add network connectivity check before sync
    - Check network state before attempting bulk sync
    - Display "لا يوجد اتصال بالإنترنت" if offline
    - Prevent sync button action when offline
    - _Requirements: 10.1, 10.2_

  - [~] 15.2 Add connectivity restored notification (optional)
    - Show subtle notification: "تم الاتصال بالإنترنت" when connectivity restored
    - Do not auto-trigger sync (manual trigger only)
    - _Requirements: 10.3, 10.4_

- [~] 16. Add Error Handling for Sync Operations
  - [~] 16.1 Handle Firestore errors during sync
    - Wrap sync operations in try-catch blocks
    - Map FirebaseException to user-friendly Arabic messages
    - Preserve failed session state for retry
    - _Requirements: 5.7, 7.4_

  - [~] 16.2 Handle network timeout errors
    - Add timeout handling for Firestore operations
    - Display: "انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى"
    - _Requirements: 5.7_

  - [~] 16.3 Handle cache errors gracefully
    - Log SQLite errors without crashing
    - Fallback to network when cache fails
    - Return empty list instead of throwing exceptions
    - _Requirements: 2.3, 3.3, 3.4_

- [ ]* 16.4 Write unit tests for error handling
  - Test network error handling
  - Test Firestore error handling
  - Test cache error handling
  - Test partial sync error scenarios
  - _Requirements: 5.7, 7.1, 7.4_

- [~] 17. Checkpoint - End-to-End Testing
  - Test complete offline workflow: view groups → create session → record attendance → sync
  - Verify sync badge updates correctly throughout workflow
  - Test partial sync scenario (manually disconnect during sync)
  - Verify data integrity after sync (check Firestore documents)
  - Ensure all tests pass
  - Ask the user if questions arise

- [~] 18. Update Dependency Injection for Sync Service
  - Update `lib/core/di/injection.dart`
  - Register BulkSyncService with dependencies
  - Ensure AttendanceCubit has access to BulkSyncService
  - _Requirements: All_

- [~] 19. Final Integration and Polish
  - [~] 19.1 Add loading states for today's sessions
    - Show loading spinner while fetching cached groups
    - Show shimmer or skeleton during background refresh
    - _Requirements: 3.1_

  - [~] 19.2 Optimize cache refresh logic
    - Implement debouncing to avoid excessive background refreshes
    - Cache last refresh timestamp to avoid redundant fetches
    - _Requirements: 2.1, 2.4_

  - [~] 19.3 Add analytics/logging (optional)
    - Log sync operations for debugging
    - Track sync success/failure rates
    - Monitor cache hit rates

- [~] 20. Final Checkpoint - Complete Feature Validation
  - Run all tests (unit, property, integration)
  - Verify all acceptance criteria are met
  - Test on multiple devices (Android/iOS if applicable)
  - Verify performance with 50+ unsynced sessions
  - Ensure all Arabic text displays correctly
  - Ask the user if questions arise

## Notes

- Tasks marked with `*` are optional testing tasks and can be skipped for faster MVP delivery
- Each task references specific requirements for traceability
- Property tests validate universal correctness properties across randomized inputs
- Unit tests validate specific examples, edge cases, and error conditions
- Checkpoints ensure incremental validation at key milestones
- The implementation follows existing code patterns in the MallawiStudy app (Drift for SQLite, BLoC for state management, Clean Architecture structure)
- All property tests should run a minimum of 100 iterations
- Arabic strings are used throughout for user-facing messages to match existing app conventions
