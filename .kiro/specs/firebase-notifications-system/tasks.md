# Implementation Plan: Firebase Notifications System

## Overview

This plan implements a comprehensive Firebase Cloud Messaging (FCM) notification system for ProfZone. The system enables teachers to send targeted notifications to students using topic-based subscriptions. Key features include device token management, role-based topic subscriptions, a teacher notification UI, notification history tracking, and a secure Cloud Function for sending notifications.

**Architecture**: Clean Architecture with Flutter (BLoC pattern, GetIt DI)  
**Packages**: firebase_messaging ^15.1.5, flutter_local_notifications ^17.2.3  
**Backend**: Firebase Cloud Functions (TypeScript)

## Tasks

- [ ] 1. Update core user model and data layer for FCM token storage
  - [ ] 1.1 Add fcmToken field to UserModel
    - Update `lib/features/auth/data/models/user_model.dart`
    - Add `final String? fcmToken;` field
    - Update constructor to include fcmToken parameter
    - Update `fromFirestore` factory to parse fcmToken from Firestore
    - Update `toFirestore` method to serialize fcmToken
    - Update `copyWith` method to include fcmToken parameter
    - Update `props` list to include fcmToken for equality comparison
    - _Requirements: 1.3_

  - [ ]* 1.2 Write property test for UserModel serialization round-trip with fcmToken
    - **Property 7: User Model Serialization Round-Trip**
    - **Validates: Requirements 1.3**
    - Test that UserModel with fcmToken serializes to Firestore and deserializes back correctly
    - Generate 100 random UserModel instances (with token, without token, null token)
    - Verify round-trip preserves fcmToken value exactly

- [ ] 2. Refactor and extend FCMService for token and subscription management
  - [ ] 2.1 Refactor existing FCMService to add token management methods
    - Update `lib/core/services/fcm_service.dart`
    - Add `handleAuthStateChange(UserModel? user)` method for login/logout handling
    - Add `_saveTokenToFirestore(String userId, String token)` method to save token to users collection (not user_tokens)
    - Add `_handleLogin(UserModel user)` method to get token and subscribe to topics
    - Add `_handleLogout()` method to clear token and unsubscribe
    - Update token refresh listener to use new save method
    - Add error handling and logging for all operations
    - _Requirements: 1.1, 1.2, 1.4, 1.5_

  - [ ] 2.2 Add role-based topic subscription logic for students
    - Implement `_subscribeToStudentTopics(String studentId)` method
    - Subscribe to "all_students" topic for all students
    - Add `subscribeToTeacherTopic(String teacherId)` public method for dynamic teacher linking
    - Add `unsubscribeFromTeacherTopic(String teacherId)` public method for teacher unlinking
    - Implement `_unsubscribeFromAllTopics(String userId)` for logout cleanup
    - Add error handling with retry scheduling using SharedPreferences
    - Add `processPendingSubscriptions(String userId)` to retry failed subscriptions on next app open
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 3.1, 3.2, 3.3_

  - [ ]* 2.3 Write property test for role-based topic subscription logic
    - **Property 1: Role-Based Topic Subscription**
    - **Validates: Requirements 2.1, 3.1, 3.2, 3.3**
    - Test that students subscribe to topics and non-students don't
    - Generate 100 users with random roles (student, teacher, admin)
    - Verify subscription logic returns correct boolean for each role

  - [ ]* 2.4 Write property test for token update detection
    - **Property 8: Token Update Detection**
    - **Validates: Requirements 1.2**
    - Test token update logic correctly identifies when update is needed
    - Generate 100 pairs of (oldToken, newToken) with various combinations
    - Verify update detection returns correct boolean

- [ ] 3. Integrate FCMService with authentication flow
  - [ ] 3.1 Update auth remote datasource to call FCMService on login
    - Update `lib/features/auth/data/datasources/auth_remote_datasource.dart`
    - Import FCMService
    - After successful login in `signInWithGoogle` method, call `FCMService.instance.handleAuthStateChange(user)`
    - After successful login in `signInWithStudentCode` method, call `FCMService.instance.handleAuthStateChange(user)`
    - Add error handling that doesn't block login if FCM setup fails
    - _Requirements: 1.1, 1.4_

  - [ ] 3.2 Update auth remote datasource to call FCMService on logout
    - In `signOut` method, call `FCMService.instance.handleAuthStateChange(null)` before signing out
    - Ensure token cleanup happens before Firebase Auth sign out
    - Add error handling that doesn't block logout
    - _Requirements: 1.5, 2.4_

  - [ ]* 3.3 Write unit test for logout token cleanup
    - Test that logout sets fcmToken to null in Firestore
    - Mock FCMService and verify handleAuthStateChange called with null
    - Verify Firestore update called with fcmToken: null

- [ ] 4. Integrate FCMService with student-teacher linking
  - [ ] 4.1 Update students remote datasource to subscribe on teacher link
    - Update `lib/features/students/data/datasources/students_remote_datasource.dart`
    - Import FCMService
    - In `linkStudentToTeacher` method (or equivalent), call `FCMService.instance.subscribeToTeacherTopic(teacherId)` after successful link
    - Add error handling with logging
    - _Requirements: 2.2, 2.5_

  - [ ] 4.2 Update students remote datasource to unsubscribe on teacher unlink
    - In `unlinkStudentFromTeacher` method (or equivalent), call `FCMService.instance.unsubscribeFromTeacherTopic(teacherId)` after successful unlink
    - Add error handling with logging
    - _Requirements: 2.3, 2.5_

  - [ ]* 4.3 Write property test for subscription round-trip
    - **Property 9: Subscription Round-Trip**
    - **Validates: Requirements 2.2, 2.3**
    - Test that linking then unlinking returns to original subscription state
    - Generate 100 student-teacher pairs
    - Verify subscription state after link/unlink cycle

- [ ] 5. Create notification feature data layer
  - [ ] 5.1 Create notification data models
    - Create `lib/features/notifications/data/models/notification_payload_model.dart`
    - Implement NotificationPayloadModel with fields: title, body, teacherName, teacherId, sentAt
    - Implement `toMap()` and `fromMap(Map<String, dynamic>)` methods
    - Create `lib/features/notifications/data/models/notification_log_model.dart`
    - Implement NotificationLogModel with fields: id, teacherId, teacherName, message, targetAudience, recipientCount, sentAt
    - Implement `fromFirestore(DocumentSnapshot)` factory method
    - Implement `toFirestore()` method
    - Add helper getters: `audienceLabel` (converts 'all'/'my_students' to Arabic), `messagePreview` (truncate to 50 chars)
    - _Requirements: 6.3, 6.4, 6.5, 13.3, 13.4_

  - [ ]* 5.2 Write property test for notification payload completeness
    - **Property 5: Notification Payload Completeness**
    - **Validates: Requirements 6.3, 6.4, 6.5**
    - Test that notification payload contains all required non-null fields
    - Generate 100 notifications with random data
    - Verify no required field is null or empty

  - [ ]* 5.3 Write property test for notification log completeness
    - **Property 11: Notification Log Completeness**
    - **Validates: Requirements 13.3, 13.4**
    - Test that notification log records contain all required fields
    - Generate 100 log records
    - Verify all fields are valid and non-null

- [ ] 6. Create notification feature domain layer
  - [ ] 6.1 Create notification repository interface
    - Create `lib/features/notifications/domain/repositories/notification_repository.dart`
    - Define abstract class NotificationRepository
    - Add method: `Future<Either<Failure, int>> sendNotification({required String teacherId, required String teacherName, required String message, required String targetAudience})`
    - Add method: `Future<Either<Failure, List<NotificationLogModel>>> getNotificationHistory({required String teacherId, int limit = 50})`
    - Add method: `Future<Either<Failure, void>> subscribeToTopic(String topic)`
    - Add method: `Future<Either<Failure, void>> unsubscribeFromTopic(String topic)`
    - _Requirements: 6.1, 6.2, 13.1_

- [ ] 7. Create notification feature data source and repository implementation
  - [ ] 7.1 Create notification remote data source interface
    - Create `lib/features/notifications/data/datasources/notification_remote_datasource.dart`
    - Define abstract class NotificationRemoteDataSource
    - Add method: `Future<int> sendNotification({required String teacherId, required String teacherName, required String message, required String targetAudience})`
    - Add method: `Future<List<NotificationLogModel>> getNotificationHistory({required String teacherId, int limit = 50})`
    - Add method: `Future<void> subscribeToTopic(String topic)`
    - Add method: `Future<void> unsubscribeFromTopic(String topic)`
    - _Requirements: 6.1, 6.2, 13.2_

  - [ ] 7.2 Implement notification remote data source
    - In same file, create NotificationRemoteDataSourceImpl class
    - Inject CloudFunctions, FirebaseFirestore, FirebaseMessaging via constructor
    - Implement `sendNotification` to call Cloud Function "sendNotification" with HttpsCallable
    - Parse response to extract recipientCount
    - Implement `getNotificationHistory` to query Firestore "notification_logs" collection filtered by teacherId, ordered by sentAt desc, limited
    - Implement `subscribeToTopic` to call FirebaseMessaging.subscribeToTopic
    - Implement `unsubscribeFromTopic` to call FirebaseMessaging.unsubscribeFromTopic
    - Add comprehensive error handling for all methods
    - _Requirements: 6.6, 6.7, 6.8, 12.1, 12.2, 13.2_

  - [ ] 7.3 Implement notification repository
    - Create `lib/features/notifications/data/repositories/notification_repository_impl.dart`
    - Implement NotificationRepository interface
    - Inject NotificationRemoteDataSource via constructor
    - Wrap each data source call with try-catch and return Either<Failure, Success>
    - Convert exceptions to appropriate Failure types (NotificationFailure, NetworkFailure, ServerFailure)
    - Ensure all user-facing error messages are in Arabic
    - _Requirements: 6.7, 11.3, 11.5_

  - [ ]* 7.4 Write unit tests for notification repository error handling
    - Test network failure scenarios
    - Test server error scenarios
    - Test permission denied scenarios
    - Verify all error messages are in Arabic

- [ ] 8. Create notification feature presentation layer - Cubits
  - [ ] 8.1 Create NotificationCubit states
    - Create `lib/features/notifications/presentation/cubit/notification_state.dart`
    - Define abstract NotificationState extends Equatable
    - Create NotificationInitial state
    - Create NotificationSending state
    - Create NotificationSent state with `final int recipientCount` field
    - Create NotificationError state with `final String message` field
    - Add proper Equatable props for each state
    - _Requirements: 6.6_

  - [ ] 8.2 Create NotificationCubit logic
    - Create `lib/features/notifications/presentation/cubit/notification_cubit.dart`
    - Inject NotificationRepository via constructor
    - Create `sendNotification({required String teacherId, required String teacherName, required String message, required String targetAudience})` method
    - Emit NotificationSending before API call
    - Call repository.sendNotification
    - On success: emit NotificationSent with recipientCount
    - On failure: emit NotificationError with Arabic error message
    - Create `reset()` method to return to NotificationInitial
    - _Requirements: 6.1, 6.2, 6.6, 6.7, 11.3_

  - [ ]* 8.3 Write unit tests for NotificationCubit
    - Mock NotificationRepository
    - Test successful notification send (emits [Sending, Sent])
    - Test failed notification send (emits [Sending, Error])
    - Test reset functionality
    - Verify correct state transitions and data

  - [ ] 8.4 Create NotificationHistoryCubit states
    - Create `lib/features/notifications/presentation/cubit/notification_history_state.dart`
    - Define abstract NotificationHistoryState extends Equatable
    - Create NotificationHistoryInitial state
    - Create NotificationHistoryLoading state
    - Create NotificationHistoryLoaded state with `final List<NotificationLogModel> logs` field
    - Create NotificationHistoryError state with `final String message` field
    - Add proper Equatable props for each state
    - _Requirements: 14.3_

  - [ ] 8.5 Create NotificationHistoryCubit logic
    - Create `lib/features/notifications/presentation/cubit/notification_history_cubit.dart`
    - Inject NotificationRepository via constructor
    - Create `loadHistory(String teacherId)` method
    - Emit NotificationHistoryLoading
    - Call repository.getNotificationHistory
    - On success: emit NotificationHistoryLoaded with logs
    - On failure: emit NotificationHistoryError with Arabic error message
    - Create `refresh(String teacherId)` method for pull-to-refresh
    - _Requirements: 14.3, 14.4, 14.6_

  - [ ]* 8.6 Write unit tests for NotificationHistoryCubit
    - Mock NotificationRepository
    - Test successful history load (emits [Loading, Loaded])
    - Test failed history load (emits [Loading, Error])
    - Test refresh functionality
    - Verify correct state transitions and data

- [ ] 9. Create notification feature presentation layer - UI Widgets
  - [ ] 9.1 Create audience selector widget
    - Create `lib/features/notifications/presentation/widgets/audience_selector.dart`
    - Create stateful widget AudienceSelector
    - Accept `ValueChanged<String?>? onChanged` callback
    - Display two radio buttons: "لكل الطلبة" (value: "all") and "لطلابي فقط" (value: "my_students")
    - Use proper RTL layout and Arabic text
    - Return selected value via callback
    - _Requirements: 5.1_

  - [ ] 9.2 Create notification message field widget
    - Create `lib/features/notifications/presentation/widgets/notification_message_field.dart`
    - Create stateful widget NotificationMessageField
    - Accept `ValueChanged<String>? onChanged` callback
    - Create multi-line TextField with maxLength: 500
    - Display character counter
    - Show warning text "الحد الأقصى 500 حرف" when length > 500
    - Use proper RTL text direction
    - _Requirements: 5.2, 5.6, 5.7_

  - [ ] 9.3 Create notification history card widget
    - Create `lib/features/notifications/presentation/widgets/notification_history_card.dart`
    - Create stateless widget NotificationHistoryCard
    - Accept NotificationLogModel as parameter
    - Display date/time (formatted in Arabic)
    - Display target audience using audienceLabel getter
    - Display message preview using messagePreview getter
    - Display recipient count
    - Add onTap callback to show full message dialog
    - Use Material Card with proper elevation and padding
    - _Requirements: 14.4, 14.5_

  - [ ]* 9.4 Write widget tests for UI components
    - Test AudienceSelector radio button interaction
    - Test NotificationMessageField character counter and validation
    - Test NotificationHistoryCard displays data correctly

- [ ] 10. Create SendNotificationScreen
  - [ ] 10.1 Create SendNotificationScreen scaffold and state management
    - Create `lib/features/notifications/presentation/screens/send_notification_screen.dart`
    - Create stateful widget SendNotificationScreen
    - Add BlocProvider for NotificationCubit
    - Create AppBar with title "إرسال إشعار" and "السجل" button
    - Create Scaffold with proper RTL directionality
    - Initialize local state variables: selectedAudience (String?), messageText (String)
    - _Requirements: 5.1, 5.2, 5.3, 14.1_

  - [ ] 10.2 Implement SendNotificationScreen form UI
    - Add AudienceSelector widget with onChanged callback to update selectedAudience
    - Add NotificationMessageField widget with onChanged callback to update messageText
    - Add "إرسال" button (ElevatedButton)
    - Implement validation logic: button enabled only when selectedAudience != null AND messageText.trim().isNotEmpty
    - Disable button and show CircularProgressIndicator when state is NotificationSending
    - _Requirements: 5.4, 5.5, 6.6_

  - [ ] 10.3 Implement SendNotificationScreen form submission
    - Get current user (teacher) from context or AuthCubit
    - On button press, call notificationCubit.sendNotification with teacherId, teacherName, messageText, selectedAudience
    - Listen to NotificationState with BlocListener
    - On NotificationSent: show SnackBar "تم إرسال الإشعار لـ X طالب", reset form, navigate back
    - On NotificationError: show SnackBar with error message
    - _Requirements: 6.6, 6.8, 13.2_

  - [ ]* 10.4 Write widget tests for SendNotificationScreen
    - Test that send button is disabled when audience not selected
    - Test that send button is disabled when message is empty
    - Test that send button is enabled when both fields are valid
    - Test that loading indicator shows during sending
    - Test that success message shows and navigates back on success

  - [ ]* 10.5 Write property test for form validation state
    - **Property 2: Form Validation State**
    - **Validates: Requirements 5.4, 5.5**
    - Test that form validation returns correct enabled/disabled state
    - Generate 100 combinations of (audience, message) states
    - Verify button enabled only when both are valid

  - [ ]* 10.6 Write property test for message length validation
    - **Property 3: Message Length Validation**
    - **Validates: Requirements 5.6**
    - Test that messages over 500 characters fail validation
    - Generate 100 messages of random lengths (0-1000)
    - Verify validation fails for length > 500

- [ ] 11. Create NotificationHistoryScreen
  - [ ] 11.1 Create NotificationHistoryScreen scaffold and state management
    - Create `lib/features/notifications/presentation/screens/notification_history_screen.dart`
    - Create stateful widget NotificationHistoryScreen
    - Add BlocProvider for NotificationHistoryCubit
    - Create AppBar with title "سجل الإشعارات"
    - Create Scaffold with proper RTL directionality
    - Call cubit.loadHistory(teacherId) in initState
    - _Requirements: 14.2, 14.3_

  - [ ] 11.2 Implement NotificationHistoryScreen list UI
    - Use BlocBuilder to listen to NotificationHistoryState
    - Show CircularProgressIndicator for NotificationHistoryLoading
    - Show error message for NotificationHistoryError
    - Show empty state message "لم ترسل أي إشعارات بعد" when logs list is empty
    - Show ListView of NotificationHistoryCard widgets for NotificationHistoryLoaded
    - Add RefreshIndicator for pull-to-refresh functionality
    - _Requirements: 14.6, 14.7_

  - [ ] 11.3 Implement notification detail dialog
    - On NotificationHistoryCard tap, show AlertDialog
    - Display full notification message (no truncation)
    - Display all metadata: date, time, audience, recipient count
    - Add "إغلاق" button to dismiss dialog
    - Use proper RTL layout
    - _Requirements: 14.5_

  - [ ]* 11.4 Write widget tests for NotificationHistoryScreen
    - Test that loading indicator shows during load
    - Test that empty state shows when no notifications
    - Test that list shows when notifications loaded
    - Test that dialog shows on card tap with full message
    - Test pull-to-refresh functionality

- [ ] 12. Integrate notification sending into Settings screen
  - [ ] 12.1 Update SettingsScreen to add "إرسال إشعار" button for teachers
    - Update `lib/features/settings/presentation/screens/settings_screen.dart`
    - Import SendNotificationScreen
    - Get current user from context (AuthCubit or provider)
    - Add conditional rendering: if user.isTeacher, show "إرسال إشعار" button
    - Place button after "إعدادات الإشعارات" button in the notifications section
    - On button tap, navigate to SendNotificationScreen
    - Use proper Material button styling (ListTile or similar)
    - _Requirements: 4.1, 4.2, 4.3, 4.4_

  - [ ]* 12.2 Write widget test for Settings screen teacher button visibility
    - Test that button shows for teacher users
    - Test that button hides for non-teacher users (student, admin)
    - Test that button navigates to SendNotificationScreen

- [ ] 13. Checkpoint - Test core notification flow end-to-end
  - Verify teacher can access send notification screen from settings
  - Verify form validation works correctly
  - Verify notification history loads and displays correctly
  - Run all unit and widget tests
  - Fix any issues before proceeding to Cloud Function implementation
  - Ensure all tests pass, ask the user if questions arise.

- [ ] 14. Create Firebase Cloud Function for sending notifications
  - [ ] 14.1 Initialize Firebase Functions project structure
    - Create `functions/` directory in project root
    - Initialize with `npm init` or use existing functions project
    - Install dependencies: `firebase-functions`, `firebase-admin`
    - Create `functions/src/` directory for TypeScript source
    - Create `functions/src/notifications/` subdirectory
    - Create `functions/tsconfig.json` with appropriate compiler options
    - _Requirements: 12.1_

  - [ ] 14.2 Create TypeScript types for notification function
    - Create `functions/src/notifications/types.ts`
    - Define SendNotificationParams interface with fields: teacherId, teacherName, message, targetAudience
    - Define SendNotificationResponse interface with fields: success (boolean), recipientCount (optional number), error (optional string)
    - Export both interfaces
    - _Requirements: 12.2_

  - [ ] 14.3 Implement sendNotification Cloud Function - authentication and validation
    - Create `functions/src/notifications/sendNotification.ts`
    - Import firebase-functions and firebase-admin
    - Create HTTPS callable function `sendNotification`
    - Verify request has authentication context (context.auth)
    - If not authenticated, throw HttpsError 'unauthenticated' with Arabic message
    - Query Firestore users collection to get caller's user document
    - Verify user.role === 'teacher'
    - If not teacher, throw HttpsError 'permission-denied' with Arabic message
    - Validate all required parameters exist (teacherId, teacherName, message, targetAudience)
    - If missing parameters, throw HttpsError 'invalid-argument' with Arabic message
    - Validate message length <= 500 characters
    - If too long, throw HttpsError 'invalid-argument' with Arabic message
    - _Requirements: 12.3, 12.4, 12.6_

  - [ ] 14.4 Implement sendNotification Cloud Function - sending logic
    - Determine target topic based on targetAudience: "all_students" for "all", "teacher_{teacherId}" for "my_students"
    - Create FCM message payload with topic, notification (title: "ProfZone", body: message), and data (teacherName, teacherId, sentAt ISO string)
    - Add Android-specific config: icon, color, sound
    - Add APNS (iOS) config: sound
    - Use admin.messaging().send(payload) to send notification
    - Catch send errors and throw HttpsError 'internal' with Arabic message
    - _Requirements: 12.4, 12.5, 12.7_

  - [ ] 14.5 Implement sendNotification Cloud Function - logging
    - After successful send, save notification log to Firestore "notification_logs" collection
    - Include fields: teacherId, teacherName, message, targetAudience, recipientCount (use 1 as placeholder), sentAt (FieldValue.serverTimestamp())
    - Return success response with recipientCount
    - _Requirements: 12.7, 13.3, 13.4_

  - [ ] 14.6 Export sendNotification function in index.ts
    - Create or update `functions/src/index.ts`
    - Import sendNotification from './notifications/sendNotification'
    - Export sendNotification for Firebase Functions deployment
    - _Requirements: 12.1_

  - [ ]* 14.7 Write integration tests for Cloud Function
    - Test authentication requirement (unauthenticated call fails)
    - Test authorization requirement (non-teacher call fails)
    - Test parameter validation (missing/invalid params fail)
    - Test successful notification send (mocked FCM)
    - Test Firestore logging after send

- [ ] 15. Create notification handler for foreground and background messages
  - [ ] 15.1 Create NotificationHandler class for message processing
    - Create `lib/core/handlers/notification_handler.dart`
    - Create NotificationHandler singleton class
    - Add method `initialize(BuildContext context)` to set up handlers
    - Import firebase_messaging and flutter_local_notifications
    - _Requirements: 7.1, 8.1, 9.1_

  - [ ] 15.2 Implement foreground message handler
    - Listen to FirebaseMessaging.onMessage stream
    - When message received in foreground, show system notification using FlutterLocalNotificationsPlugin
    - Use BigTextStyle for Android to allow expandable notification
    - Display notification with title: "ProfZone", subtitle: teacherName from data, body: message
    - Show in-app SnackBar with teacher name and message preview (limited to 50 chars)
    - Auto-dismiss SnackBar after 5 seconds
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 8.1, 8.2, 8.3, 8.4, 8.5_

  - [ ] 15.3 Implement background message handler
    - Register top-level background message handler function (annotated with @pragma('vm:entry-point'))
    - When message received in background/terminated, show system notification
    - Use same BigTextStyle format as foreground
    - Ensure format consistency with foreground notifications
    - _Requirements: 9.1, 9.2_

  - [ ] 15.4 Implement notification tap handler
    - Listen to notification tap events (onMessageOpenedApp, getInitialMessage)
    - When notification tapped from background, open app to home screen
    - Log notification interaction
    - _Requirements: 9.3, 9.4_

  - [ ]* 15.5 Write property test for notification display completeness
    - **Property 6: Notification Display Completeness**
    - **Validates: Requirements 7.2, 7.3, 7.4, 7.5**
    - Test that formatted notification includes all required fields
    - Generate 100 notification payloads with random data
    - Verify formatted output contains title, subtitle, body, icon

  - [ ]* 15.6 Write property test for notification format consistency
    - **Property 14: Notification Format Consistency**
    - **Validates: Requirements 9.2**
    - Test that foreground and background notifications use same format
    - Generate 100 notifications processed in both modes
    - Verify format structure is identical

- [ ] 16. Integrate NotificationHandler with app initialization
  - [ ] 16.1 Initialize NotificationHandler in main app startup
    - Update `lib/main.dart` to import NotificationHandler
    - Call `NotificationHandler.instance.initialize(context)` after app initialization
    - Ensure this happens after Firebase initialization
    - _Requirements: 7.1, 8.1, 9.1_

  - [ ] 16.2 Request notification permissions at appropriate time
    - In FCMService.initialize(), request notification permissions using FirebaseMessaging.requestPermission
    - Handle permission grant: continue with token setup
    - Handle permission denial: log warning, do not block app usage, skip notification setup
    - _Requirements: 10.1, 10.2, 10.3, 10.4_

  - [ ]* 16.3 Write unit test for permission denial handling
    - Test that app continues to work when permission denied
    - Verify no token is saved when permission denied
    - Verify no subscriptions are made when permission denied

- [ ] 17. Register NotificationRepository and Cubits with dependency injection
  - [ ] 17.1 Register notification data sources and repositories in GetIt
    - Update `lib/core/di/injection_container.dart` (or equivalent DI setup file)
    - Register NotificationRemoteDataSourceImpl as singleton
    - Inject FirebaseFunctions, FirebaseFirestore, FirebaseMessaging dependencies
    - Register NotificationRepositoryImpl as singleton
    - Inject NotificationRemoteDataSource dependency
    - _Requirements: 6.1, 12.1_

  - [ ] 17.2 Register notification Cubits in GetIt
    - Register NotificationCubit as factory (new instance per request)
    - Inject NotificationRepository dependency
    - Register NotificationHistoryCubit as factory
    - Inject NotificationRepository dependency
    - _Requirements: 8.2, 8.5_

- [ ] 18. Add error logging with contextual information
  - [ ] 18.1 Review and enhance error logging in FCMService
    - Ensure all FCM operations log errors with AppLogger.error
    - Include contextual info: userId for token operations, userId + topic for subscriptions
    - Verify all user-facing error messages are in Arabic
    - _Requirements: 11.1, 11.2, 11.4, 11.5_

  - [ ] 18.2 Review and enhance error logging in NotificationRepository
    - Ensure notification send failures log teacherId, targetAudience, error message
    - Verify all user-facing error messages are in Arabic
    - _Requirements: 11.3, 11.5_

  - [ ]* 18.3 Write property test for error logging context
    - **Property 12: Error Logging Context**
    - **Validates: Requirements 11.1, 11.2, 11.3, 11.4**
    - Test that error logs include appropriate contextual information
    - Generate 100 error scenarios (token, subscription, send failures)
    - Verify log messages contain required context fields

  - [ ]* 18.4 Write property test for error message localization
    - **Property 13: Error Message Localization**
    - **Validates: Requirements 11.5**
    - Test that all user-facing error messages are in Arabic
    - Generate 100 error scenarios across all features
    - Verify error messages contain Arabic characters (no English)

- [ ] 19. Add Firestore security rules for notification_logs collection
  - [ ] 19.1 Create or update Firestore security rules
    - Update `firestore.rules` file in project root
    - Add rule for `notification_logs` collection
    - Allow read for authenticated users where request.auth.uid == resource.data.teacherId
    - Deny all write operations (only Cloud Functions can write)
    - _Requirements: 13.4_

- [ ] 20. Create routing and navigation for notification screens
  - [ ] 20.1 Register notification screen routes
    - Update app routing configuration (e.g., `lib/core/routes/app_routes.dart` or equivalent)
    - Add route for SendNotificationScreen (e.g., '/notifications/send')
    - Add route for NotificationHistoryScreen (e.g., '/notifications/history')
    - Configure proper route transitions and RTL directionality
    - _Requirements: 4.3, 14.2_

- [ ] 21. Update audience routing logic
  - [ ]* 21.1 Write property test for audience-based topic routing
    - **Property 4: Audience-Based Topic Routing**
    - **Validates: Requirements 6.1, 6.2**
    - Test that topic selection logic returns correct topic for each audience
    - Generate 100 notification requests with random audiences ("all", "my_students")
    - Verify topic is "all_students" for "all", "teacher_{id}" for "my_students"

- [ ] 22. Final checkpoint - Integration and end-to-end testing
  - Deploy Cloud Function to Firebase project
  - Test complete notification flow: teacher sends notification → Cloud Function processes → students receive notification
  - Test foreground notification handling (app open)
  - Test background notification handling (app in background)
  - Test notification tap navigation
  - Test notification history display
  - Verify token management on login/logout
  - Verify topic subscriptions on student-teacher linking/unlinking
  - Run all unit, widget, and property tests
  - Fix any issues
  - Ensure all tests pass, ask the user if questions arise.

- [ ] 23. Documentation and cleanup
  - [ ] 23.1 Update README or documentation with notification system usage
    - Document how teachers send notifications
    - Document notification topics structure
    - Document Cloud Function deployment steps
    - Document Firestore security rules requirements
    - _Requirements: All_

  - [ ] 23.2 Clean up debug logging and unused code
    - Remove any debug print statements
    - Remove unused imports
    - Ensure all AppLogger calls are appropriate (not too verbose)
    - _Requirements: All_

## Notes

- **Tasks marked with `*` are optional** and can be skipped for faster MVP delivery. These include property-based tests, unit tests, and widget tests.
- **Core implementation tasks (without `*`) must be completed** to have a functional notification system.
- **Property tests validate universal correctness properties** defined in the design document and provide high confidence across diverse inputs.
- **Unit tests validate specific examples and edge cases** that complement property tests.
- **Checkpoints ensure incremental validation** and allow for course correction before proceeding.
- **Each task references specific requirements** from requirements.md for traceability.
- **All user-facing text must be in Arabic**, while internal logs can be in English.
- **Firebase packages already exist** in pubspec.yaml: firebase_messaging ^15.1.5, flutter_local_notifications ^17.2.3
- **FCMService already exists** but needs refactoring to support the new token management and subscription patterns.
- **Clean Architecture pattern** is followed throughout: Data Layer → Domain Layer → Presentation Layer.
- **BLoC pattern with Cubits** for state management in the presentation layer.
- **GetIt** is used for dependency injection.

## Task Dependency Graph

```json
{
  "waves": [
    {
      "id": 0,
      "tasks": ["1.1", "14.1", "19.1", "23.1"]
    },
    {
      "id": 1,
      "tasks": ["1.2", "2.1", "14.2", "23.2"]
    },
    {
      "id": 2,
      "tasks": ["2.2", "14.3"]
    },
    {
      "id": 3,
      "tasks": ["2.3", "2.4", "14.4"]
    },
    {
      "id": 4,
      "tasks": ["3.1", "3.2", "14.5"]
    },
    {
      "id": 5,
      "tasks": ["3.3", "4.1", "4.2", "14.6"]
    },
    {
      "id": 6,
      "tasks": ["4.3", "5.1", "14.7"]
    },
    {
      "id": 7,
      "tasks": ["5.2", "5.3", "6.1"]
    },
    {
      "id": 8,
      "tasks": ["7.1"]
    },
    {
      "id": 9,
      "tasks": ["7.2"]
    },
    {
      "id": 10,
      "tasks": ["7.3"]
    },
    {
      "id": 11,
      "tasks": ["7.4", "8.1"]
    },
    {
      "id": 12,
      "tasks": ["8.2", "8.4"]
    },
    {
      "id": 13,
      "tasks": ["8.3", "8.5"]
    },
    {
      "id": 14,
      "tasks": ["8.6", "9.1", "9.2", "9.3"]
    },
    {
      "id": 15,
      "tasks": ["9.4", "10.1"]
    },
    {
      "id": 16,
      "tasks": ["10.2"]
    },
    {
      "id": 17,
      "tasks": ["10.3"]
    },
    {
      "id": 18,
      "tasks": ["10.4", "10.5", "10.6", "11.1"]
    },
    {
      "id": 19,
      "tasks": ["11.2"]
    },
    {
      "id": 20,
      "tasks": ["11.3"]
    },
    {
      "id": 21,
      "tasks": ["11.4", "12.1"]
    },
    {
      "id": 22,
      "tasks": ["12.2", "15.1"]
    },
    {
      "id": 23,
      "tasks": ["15.2", "15.3", "15.4"]
    },
    {
      "id": 24,
      "tasks": ["15.5", "15.6", "16.1"]
    },
    {
      "id": 25,
      "tasks": ["16.2"]
    },
    {
      "id": 26,
      "tasks": ["16.3", "17.1"]
    },
    {
      "id": 27,
      "tasks": ["17.2", "18.1", "18.2"]
    },
    {
      "id": 28,
      "tasks": ["18.3", "18.4", "20.1"]
    },
    {
      "id": 29,
      "tasks": ["21.1"]
    }
  ]
}
```
