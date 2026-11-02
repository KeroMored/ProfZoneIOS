# Implementation Plan: Teacher Video Playlists System

## Overview

This implementation plan breaks down the Teacher Video Playlists System into sequential, actionable coding tasks. The feature implements a complete video playlist management system with Clean Architecture, Cubit state management, YouTube video integration, and flexible access control (free for all, free for enrolled students, paid for guests/free for enrolled, paid for all).

The implementation follows the existing Flutter project patterns with Clean Architecture (data/domain/presentation layers), get_it dependency injection, go_router navigation, and Cubit-based state management. All code will be written in **Dart** to match the existing project.

## Tasks

- [x] 1. Set up project structure and add dependencies
  - Create folder structure: lib/features/playlists/{data, domain, presentation}
  - Add youtube_player_flutter dependency to pubspec.yaml
  - Add uuid package dependency (if not already present)
  - Create basic folder structure for models, datasources, repositories, entities, screens, widgets, and cubits
  - _Requirements: 8.9, 9.7_

- [x] 2. Implement data models and enums
  - [x] 2.1 Create AccessType enum with display names and helper methods
    - Implement AccessType enum (FREE_FOR_ALL, FREE_FOR_ENROLLED, PAID_FOR_GUESTS_FREE_FOR_ENROLLED, PAID_FOR_ALL)
    - Add extension methods: displayName, requiresGroups, requiresPrice, isPaid, toFirestore, fromFirestore
    - _Requirements: 1.3, 1.4_

  - [x] 2.2 Create PaymentMethod enum with display names
    - Implement PaymentMethod enum (CASH, INSTAPAY, OTHER)
    - Add extension methods: displayName, toFirestore, fromFirestore
    - _Requirements: 4.3_

  - [x] 2.3 Create PlaylistModel with Firestore serialization
    - Implement PlaylistModel with fields: id, teacherId, title, description, accessType, selectedGroupIds, price, thumbnailUrl, videoCount, createdAt, updatedAt
    - Add fromFirestore factory constructor
    - Add toFirestore method
    - Add copyWith method
    - Extend Equatable for value comparison
    - _Requirements: 1.2, 1.5, 1.9_

  - [x] 2.4 Create VideoModel with YouTube ID extraction
    - Implement VideoModel with fields: id, playlistId, youtubeUrl, videoId, title, description, orderIndex, durationSeconds, createdAt, updatedAt
    - Add fromFirestore factory constructor
    - Add toFirestore method
    - Add copyWith method
    - Extend Equatable for value comparison
    - _Requirements: 2.2, 2.4, 2.7, 2.9_

  - [x] 2.5 Create UnlockRecordModel with payment tracking
    - Implement UnlockRecordModel with fields: id, teacherId, playlistId, studentId, unlockedAt, paymentMethod, notes
    - Add fromFirestore factory constructor
    - Add toFirestore method
    - Extend Equatable for value comparison
    - _Requirements: 4.5, 4.6_

- [x] 3. Implement domain entities
  - [x] 3.1 Create Playlist entity
    - Define Playlist entity matching PlaylistModel structure
    - Use as the domain representation of playlist data
    - _Requirements: 8.4_

  - [x] 3.2 Create Video entity
    - Define Video entity matching VideoModel structure
    - Use as the domain representation of video data
    - _Requirements: 8.4_

  - [x] 3.3 Create UnlockRecord entity
    - Define UnlockRecord entity matching UnlockRecordModel structure
    - Use as the domain representation of unlock data
    - _Requirements: 8.4_

- [ ] 4. Implement remote data sources
  - [ ] 4.1 Create PlaylistsRemoteDataSource interface and implementation
    - Define abstract methods: getTeacherPlaylists, createPlaylist, updatePlaylist, deletePlaylist, getPlaylistById, getAccessiblePlaylists, hasAccess
    - Implement PlaylistsRemoteDataSourceImpl with FirebaseFirestore
    - Add pagination support with DocumentSnapshot cursors (20 items per page)
    - Implement getAccessiblePlaylists with multiple queries for different access types
    - Implement hasAccess with access control logic
    - Use batch operations for deletePlaylist to handle cascade deletion
    - _Requirements: 1.1, 1.5, 3.1, 3.2, 3.3, 3.4, 7.1, 7.7_

  - [ ] 4.2 Create VideosRemoteDataSource interface and implementation
    - Define abstract methods: getVideos, createVideo, updateVideo, deleteVideo, reorderVideos, extractYoutubeVideoId
    - Implement VideosRemoteDataSourceImpl with FirebaseFirestore
    - Add pagination support with DocumentSnapshot cursors (20 items per page)
    - Implement extractYoutubeVideoId with regex patterns for different YouTube URL formats
    - Implement reorderVideos with batch updates
    - Use batch operations for createVideo and deleteVideo to maintain videoCount atomically
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 7.1, 7.2, 7.7_

  - [x] 4.3 Create UnlocksRemoteDataSource interface and implementation
    - Define abstract methods: createUnlock, deleteUnlock, getPlaylistUnlocks, getStudentUnlocks
    - Implement UnlocksRemoteDataSourceImpl with FirebaseFirestore
    - Store unlock records in playlist_unlocks collection (root level, not subcollection)
    - _Requirements: 4.5, 4.6, 4.7, 4.9_

- [x] 5. Implement domain repositories (interfaces)
  - [x] 5.1 Create PlaylistsRepository interface
    - Define abstract methods matching PlaylistsRemoteDataSource
    - Place in lib/features/playlists/domain/repositories/
    - _Requirements: 8.1_

  - [x] 5.2 Create VideosRepository interface
    - Define abstract methods matching VideosRemoteDataSource
    - Place in lib/features/playlists/domain/repositories/
    - _Requirements: 8.1_

  - [x] 5.3 Create UnlocksRepository interface
    - Define abstract methods matching UnlocksRemoteDataSource
    - Place in lib/features/playlists/domain/repositories/
    - _Requirements: 8.1_

- [ ] 6. Implement repository implementations
  - [ ] 6.1 Create PlaylistsRepositoryImpl with validation
    - Implement PlaylistsRepository interface
    - Add input validation: title (1-100 chars), description (max 500 chars), group selection for required access types, price > 0 for paid access
    - Delegate all operations to PlaylistsRemoteDataSource
    - Wrap errors with repository-level error messages
    - _Requirements: 1.2, 8.8, 9.1, 9.2, 9.3, 9.4_

  - [ ] 6.2 Create VideosRepositoryImpl with URL validation
    - Implement VideosRepository interface
    - Add YouTube URL validation before creating/updating videos
    - Delegate all operations to VideosRemoteDataSource
    - Wrap errors with repository-level error messages
    - _Requirements: 2.3, 8.8, 9.5_

  - [ ] 6.3 Create UnlocksRepositoryImpl
    - Implement UnlocksRepository interface
    - Delegate all operations to UnlocksRemoteDataSource
    - Wrap errors with repository-level error messages
    - _Requirements: 8.8_

- [ ] 7. Implement state management (Cubits and States)
  - [ ] 7.1 Create PlaylistsState classes
    - Define PlaylistsState abstract class
    - Create states: PlaylistsInitial, PlaylistsLoading, PlaylistsLoaded (with pagination fields), PlaylistsLoadingMore, PlaylistsError, PlaylistCreating, PlaylistCreated, PlaylistUpdating, PlaylistUpdated, PlaylistDeleting, PlaylistDeleted, PlaylistDetailLoaded
    - All states extend Equatable with proper props
    - _Requirements: 8.3, 8.7_

  - [ ] 7.2 Create VideosState classes
    - Define VideosState abstract class
    - Create states: VideosInitial, VideosLoading, VideosLoaded (with pagination fields), VideosLoadingMore, VideosError, VideoCreating, VideoCreated, VideoUpdating, VideoUpdated, VideoDeleting, VideoDeleted, VideoReordering, VideoReordered, VideoPlayerReady
    - All states extend Equatable with proper props
    - _Requirements: 8.3, 8.7_

  - [ ] 7.3 Create UnlocksState classes
    - Define UnlocksState abstract class
    - Create states: UnlocksInitial, UnlocksLoading, UnlocksLoaded, UnlocksError, UnlockCreating, UnlockCreated, UnlockDeleting, UnlockDeleted
    - All states extend Equatable with proper props
    - _Requirements: 8.3, 8.7_

  - [ ] 7.4 Create PlaylistsCubit with business logic
    - Implement methods: loadTeacherPlaylists, loadMorePlaylists, createPlaylist, updatePlaylist, deletePlaylist, loadPlaylistById, loadAccessiblePlaylists, checkAccess
    - Inject PlaylistsRepository and UnlocksRepository
    - Emit appropriate states for each operation
    - Implement pagination with DocumentSnapshot cursor
    - Handle errors and emit error states
    - _Requirements: 1.1, 1.6, 1.7, 1.8, 3.1, 3.2, 3.3, 3.4, 7.1, 7.3, 7.4, 8.7, 8.8, 9.6_

  - [ ] 7.5 Create VideosCubit with video management
    - Implement methods: loadVideos, loadMoreVideos, createVideo, updateVideo, deleteVideo, reorderVideos, loadVideoForPlayer
    - Inject VideosRepository
    - Emit appropriate states for each operation
    - Implement pagination with DocumentSnapshot cursor
    - Handle errors and emit error states
    - _Requirements: 2.1, 2.5, 2.6, 2.8, 5.1, 5.3, 7.1, 7.2, 8.7, 8.8, 9.6_

  - [ ] 7.6 Create UnlocksCubit with unlock management
    - Implement methods: loadPlaylistUnlocks, loadStudentUnlocks, createUnlock, deleteUnlock
    - Inject UnlocksRepository
    - Emit appropriate states for each operation
    - Handle errors and emit error states
    - _Requirements: 4.1, 4.2, 4.6, 4.7, 4.9, 8.7, 8.8, 9.6_

- [ ] 8. Checkpoint - Data layer and state management verification
  - Ensure all models serialize/deserialize correctly
  - Verify repository validation logic works
  - Ensure cubits emit correct states
  - Ask the user if questions arise

- [ ] 9. Implement reusable UI widgets
  - [ ] 9.1 Create PlaylistCard widget
    - Display playlist thumbnail, title, description, video count, access badge
    - Show lock overlay for inaccessible playlists
    - Include edit and delete actions for teacher view
    - Handle tap events for navigation
    - _Requirements: 1.9, 1.10, 3.5, 3.6_

  - [ ] 9.2 Create VideoCard widget
    - Display video thumbnail (from YouTube), title, description, duration
    - Include edit, delete, and reorder actions for teacher view
    - Handle tap events for playback
    - _Requirements: 2.7_

  - [ ] 9.3 Create AccessControlBadge widget
    - Display visual indicator for access type
    - Show price for paid playlists
    - Use color coding: green for free, blue for enrolled, orange for mixed, purple/red for paid
    - Display lock icon when playlist is locked
    - _Requirements: 3.5, 3.8_

  - [ ] 9.4 Create PlaylistForm widget
    - Create form with fields: title, description, access type dropdown, group multi-selector, price input
    - Implement conditional field visibility based on access type
    - Add form validation with inline error messages
    - Support both create and edit modes
    - _Requirements: 1.2, 1.3, 1.4, 1.6, 9.1, 9.2, 9.3, 9.4, 9.8_

  - [ ] 9.5 Create UnlockDialog widget
    - Display student search/selection interface
    - Add payment method selector (CASH, INSTAPAY, OTHER)
    - Include optional notes text field
    - Show confirmation before unlock
    - _Requirements: 4.2, 4.3, 4.4_

- [ ] 10. Implement teacher screens
  - [ ] 10.1 Create TeacherPlaylistsScreen
    - Display paginated grid/list of teacher's playlists
    - Add floating action button to create new playlist
    - Implement pull-to-refresh
    - Add infinite scroll for pagination
    - Show loading, error, and empty states
    - Navigate to PlaylistVideosScreen on card tap
    - Navigate to ManagePlaylistScreen for edit/create
    - _Requirements: 1.1, 1.6, 7.1, 7.2, 7.4, 7.8, 9.9_

  - [ ] 10.2 Create ManagePlaylistScreen
    - Use PlaylistForm widget for create/edit operations
    - Load groups list for selection
    - Handle form submission with PlaylistsCubit
    - Show success/error snackbars
    - Navigate back on successful save
    - _Requirements: 1.2, 1.6, 9.6, 9.8_

  - [ ] 10.3 Create PlaylistVideosScreen (teacher view)
    - Display videos list ordered by orderIndex
    - Add floating action button to add new video
    - Show video count and playlist metadata at top
    - Include reorder functionality (drag-and-drop or up/down buttons)
    - Add actions button for "Unlock Management" navigation
    - Handle video deletion with confirmation dialog
    - Navigate to video player on video tap
    - _Requirements: 2.1, 2.5, 2.6, 2.8, 4.1, 7.2_

  - [ ] 10.4 Create UnlockManagementScreen
    - Display list of unlock records for the playlist
    - Show student names, unlock dates, payment methods, and notes
    - Add floating action button to create new unlock
    - Implement unlock revocation with confirmation
    - Use UnlockDialog widget for creating unlocks
    - _Requirements: 4.1, 4.2, 4.7, 4.9_

- [ ] 11. Implement student screens
  - [ ] 11.1 Create StudentPlaylistsScreen
    - Display accessible playlists based on access control logic
    - Use PlaylistCard widget with lock indicators
    - Show payment instructions for locked playlists
    - Navigate to PlaylistVideosScreen on unlocked playlist tap
    - Show access denied message for locked playlists with enrollment/payment info
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8_

  - [ ] 11.2 Create PlaylistVideosScreen (student view)
    - Display videos list if access is granted
    - Show playlist metadata at top
    - Navigate to video player on video tap
    - Handle locked state with access denied message
    - _Requirements: 3.7, 3.8, 5.8_

  - [ ] 11.3 Create VideoPlayerScreen
    - Integrate youtube_player_flutter for video playback
    - Display video title and description
    - Implement full-screen capability
    - Show "Next Video" button when available
    - Handle video finish to auto-suggest next video
    - Handle network and invalid URL errors gracefully
    - Add back button to return to playlist
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6, 5.7, 5.8_

- [ ] 12. Navigation integration
  - [ ] 12.1 Add sixth tab to TeacherBottomNav
    - Modify lib/features/home/presentation/widgets/teacher/teacher_bottom_nav.dart
    - Add new BottomNavigationBarItem with video_library icon and "الفيديوهات" label
    - Ensure existing five tabs remain in order
    - _Requirements: 6.1, 6.3, 6.4_

  - [ ] 12.2 Update TeacherDashboardScreen to handle playlists tab
    - Add case for index 5 in tab switching logic
    - Display TeacherPlaylistsScreen when playlists tab is selected
    - Pass teacherId to TeacherPlaylistsScreen
    - _Requirements: 6.2, 6.6_

  - [ ] 12.3 Add playlist routes to app_router
    - Add route for /teacher-playlists/:teacherId
    - Add route for /student-playlists/:studentId
    - Add route for /playlist-videos/:teacherId/:playlistId with isStudent extra parameter
    - Add route for /video-player/:videoId with video and nextVideo extra parameters
    - Add route for /unlock-management/:teacherId/:playlistId with playlist extra parameter
    - _Requirements: 6.5_

- [ ] 13. Dependency injection setup
  - [ ] 13.1 Register data sources in get_it
    - Register PlaylistsRemoteDataSourceImpl
    - Register VideosRemoteDataSourceImpl
    - Register UnlocksRemoteDataSourceImpl
    - Inject FirebaseFirestore and Uuid instances
    - _Requirements: 8.6_

  - [ ] 13.2 Register repositories in get_it
    - Register PlaylistsRepositoryImpl as PlaylistsRepository
    - Register VideosRepositoryImpl as VideosRepository
    - Register UnlocksRepositoryImpl as UnlocksRepository
    - Inject corresponding data sources
    - _Requirements: 8.6_

  - [ ] 13.3 Register cubits in get_it
    - Register PlaylistsCubit as factory
    - Register VideosCubit as factory
    - Register UnlocksCubit as factory
    - Inject corresponding repositories
    - _Requirements: 8.6_

- [ ] 14. Checkpoint - UI and navigation verification
  - Test navigation flow from teacher dashboard to all screens
  - Verify student can access playlists appropriately
  - Ensure all widgets display correctly
  - Test form validation and error handling
  - Ask the user if questions arise

- [ ] 15. Implement Firestore security rules
  - [ ] 15.1 Add playlist security rules
    - Create rules for teachers/{teacherId}/playlists collection
    - Allow read/write only to owning teacher
    - Allow students to read based on access type and enrollment
    - Validate required fields on create/update
    - _Requirements: 10.1, 10.3, 10.4, 10.10_

  - [ ] 15.2 Add video security rules
    - Create rules for teachers/{teacherId}/playlists/{playlistId}/videos subcollection
    - Allow read/write only to owning teacher
    - Allow students to read if they have access to parent playlist
    - _Requirements: 10.2, 10.10_

  - [ ] 15.3 Add unlock security rules
    - Create rules for playlist_unlocks collection
    - Allow teachers to create and delete their own unlock records
    - Allow students to read their own unlock records
    - Validate teacherId matches auth.uid for teachers
    - Validate studentId references existing student document
    - _Requirements: 10.6, 10.7, 10.8, 10.9_

  - [ ] 15.4 Create composite indexes for efficient queries
    - Add index for (teacherId, accessType)
    - Add index for (teacherId, accessType, selectedGroupIds)
    - Add index for (studentId, playlistId) in playlist_unlocks
    - Add index for (playlistId, orderIndex) in videos subcollection
    - Document indexes in a separate file for Firebase Console setup
    - _Requirements: 3.9, 7.6_

- [ ] 16. Optional enhancements
  - [ ]* 16.1 Add thumbnail upload functionality
    - Implement image picker for playlist thumbnails
    - Upload to Firebase Storage
    - Store thumbnail URLs in playlist documents
    - _Requirements: 1.9_

  - [ ]* 16.2 Implement offline caching
    - Cache playlist and video metadata using local storage
    - Display cached data with staleness indicator when offline
    - Sync changes when connection is restored
    - _Requirements: 7.4, 7.5, 9.9_

  - [ ]* 16.3 Add analytics tracking
    - Track video views per student
    - Record watch time and completion rates
    - Create analytics dashboard for teachers
    - _Requirements: 7.8_

  - [ ]* 16.4 Implement search and filtering
    - Add search bar to playlist lists
    - Filter by access type
    - Sort by date, title, or video count
    - _Requirements: 7.8_

  - [ ]* 16.5 Add bulk operations
    - Enable multi-select for playlists
    - Implement bulk delete
    - Add bulk unlock for multiple students
    - _Requirements: 4.1_

- [ ] 17. Final integration and testing
  - Test complete teacher workflow: create playlist → add videos → set access → unlock for students
  - Test complete student workflow: view playlists → check access → watch videos
  - Verify pagination works correctly for large datasets
  - Test error handling for network failures and invalid data
  - Verify security rules prevent unauthorized access
  - Test all navigation paths and back navigation
  - Ensure all form validations work correctly
  - Verify YouTube player handles different URL formats
  - Test access control logic for all four access types
  - Ensure unlock system works correctly with payment tracking


## Notes

- Tasks marked with `*` are optional enhancements and can be skipped for faster MVP delivery
- The implementation follows existing project patterns: Clean Architecture, Cubit state management, get_it dependency injection, and go_router navigation
- All code is written in **Dart** to match the existing Flutter project
- Each task references specific requirements for traceability
- Checkpoints (tasks 8, 14) ensure incremental validation before proceeding
- Security rules and indexes (task 15) are critical for production deployment
- The feature integrates seamlessly with existing teacher and student dashboards
- YouTube video playback uses the youtube_player_flutter package
- Access control supports four types: free for all, free for enrolled, paid for guests/free for enrolled, and paid for all
- Pagination is implemented throughout with 20 items per page using Firestore cursors
- All data operations use batch writes where appropriate for atomicity
- Form validation happens at the repository layer before Firestore operations
- Error handling provides user-friendly messages while logging technical details

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1", "2.1", "2.2"] },
    { "id": 1, "tasks": ["2.3", "2.4", "2.5"] },
    { "id": 2, "tasks": ["3.1", "3.2", "3.3"] },
    { "id": 3, "tasks": ["4.1", "4.2", "4.3"] },
    { "id": 4, "tasks": ["5.1", "5.2", "5.3"] },
    { "id": 5, "tasks": ["6.1", "6.2", "6.3"] },
    { "id": 6, "tasks": ["7.1", "7.2", "7.3"] },
    { "id": 7, "tasks": ["7.4", "7.5", "7.6"] },
    { "id": 8, "tasks": ["8"] },
    { "id": 9, "tasks": ["9.1", "9.2", "9.3"] },
    { "id": 10, "tasks": ["9.4", "9.5"] },
    { "id": 11, "tasks": ["10.1", "10.2", "11.1"] },
    { "id": 12, "tasks": ["10.3", "10.4", "11.2", "11.3"] },
    { "id": 13, "tasks": ["12.1", "12.2"] },
    { "id": 14, "tasks": ["12.3"] },
    { "id": 15, "tasks": ["13.1"] },
    { "id": 16, "tasks": ["13.2"] },
    { "id": 17, "tasks": ["13.3"] },
    { "id": 18, "tasks": ["14"] },
    { "id": 19, "tasks": ["15.1", "15.2", "15.3"] },
    { "id": 20, "tasks": ["15.4"] },
    { "id": 21, "tasks": ["16.1", "16.2", "16.3", "16.4", "16.5"] },
    { "id": 22, "tasks": ["17"] }
  ]
}
```
