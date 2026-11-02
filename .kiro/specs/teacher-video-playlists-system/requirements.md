# Requirements Document

## Introduction

The Teacher Video Playlists System enables teachers to create, manage, and distribute educational video content through organized playlists with flexible access control. The system supports YouTube-only video streaming with four distinct access types (free for all, free for enrolled students, paid for guests/free for enrolled, paid for all) and manual unlock mechanisms for paid content. Teachers manage playlists through a dedicated tab in their dashboard, while students access unlocked content through their student dashboard.

## Glossary

- **Playlist_System**: The complete video playlists management feature
- **Teacher_Dashboard**: The main interface where teachers manage their content (existing with 5 tabs)
- **Playlists_Tab**: New sixth tab in Teacher_Dashboard for playlist management
- **Playlist**: A collection of videos with metadata, access control settings, and pricing
- **Video**: An individual video entry containing YouTube URL and metadata within a Playlist
- **Student**: A user with role="student" who can view unlocked playlists
- **Teacher**: A user with role="teacher" who creates and manages playlists
- **Enrolled_Student**: A Student who is member of at least one Group belonging to the Teacher
- **Access_Type**: Enum defining playlist visibility (FREE_FOR_ALL, FREE_FOR_ENROLLED, PAID_FOR_GUESTS_FREE_FOR_ENROLLED, PAID_FOR_ALL)
- **Unlock_Record**: A Firestore document granting a Student access to a paid Playlist
- **Group**: An existing collection representing a class/cohort taught by a Teacher
- **Pagination_Cursor**: A DocumentSnapshot used for efficient Firestore pagination
- **YouTube_Player**: The youtube_player_flutter package component for video playback
- **Remote_Data_Source**: The layer in Clean Architecture that interfaces with Firestore
- **Repository**: The layer in Clean Architecture that coordinates data operations
- **Cubit**: The state management pattern used for business logic
- **Payment_Confirmation**: External payment validation (cash/InstaPay) before manual unlock

## Requirements

### Requirement 1: Playlist Management

**User Story:** As a Teacher, I want to create and manage video playlists with access control settings, so that I can organize my educational content and control who can access it.

#### Acceptance Criteria

1. WHEN the Teacher navigates to the Playlists_Tab, THE Playlist_System SHALL display all playlists owned by the Teacher with pagination of 20 items per page
2. WHEN the Teacher creates a new Playlist, THE Playlist_System SHALL require title, description, and Access_Type fields
3. WHERE Access_Type is FREE_FOR_ENROLLED or PAID_FOR_GUESTS_FREE_FOR_ENROLLED, THE Playlist_System SHALL require selection of at least one Group
4. WHERE Access_Type is PAID_FOR_ALL or PAID_FOR_GUESTS_FREE_FOR_ENROLLED, THE Playlist_System SHALL require a numeric price field greater than zero
5. WHEN the Teacher saves a Playlist, THE Playlist_System SHALL write the document to teachers/{teacherId}/playlists/{playlistId} in Firestore
6. WHEN the Teacher edits an existing Playlist, THE Playlist_System SHALL allow modification of title, description, Access_Type, selected groups, and price
7. WHEN the Teacher deletes a Playlist, THE Playlist_System SHALL prompt for confirmation before deletion
8. WHEN the Teacher confirms Playlist deletion, THE Playlist_System SHALL delete the playlist document and all nested video subcollection documents
9. THE Playlist_System SHALL store thumbnailUrl field for each Playlist to display preview images
10. THE Playlist_System SHALL cache thumbnail images locally to minimize network requests

### Requirement 2: Video Management Within Playlists

**User Story:** As a Teacher, I want to add YouTube videos to my playlists with proper metadata, so that students can watch structured educational content.

#### Acceptance Criteria

1. WHEN the Teacher opens a Playlist, THE Playlist_System SHALL lazy-load videos from teachers/{teacherId}/playlists/{playlistId}/videos subcollection with pagination of 20 items per page
2. WHEN the Teacher adds a new Video to a Playlist, THE Playlist_System SHALL require youtubeUrl, title, and description fields
3. WHEN the Teacher provides a youtubeUrl, THE Playlist_System SHALL validate the URL format against YouTube URL patterns
4. WHEN the Teacher saves a Video, THE Playlist_System SHALL extract the YouTube video ID from the URL and store it in the videoId field
5. WHEN the Teacher reorders videos, THE Playlist_System SHALL update the orderIndex field for affected Video documents
6. WHEN the Teacher deletes a Video, THE Playlist_System SHALL remove only that Video document from the subcollection
7. THE Playlist_System SHALL store duration field in seconds for each Video to display video length
8. THE Playlist_System SHALL allow the Teacher to edit Video metadata (title, description, youtubeUrl) after creation
9. WHEN a Video is saved, THE Playlist_System SHALL store createdAt and updatedAt timestamps

### Requirement 3: Student Access Control

**User Story:** As a Student, I want to view playlists I have access to based on enrollment and payment status, so that I can watch educational content provided by my teachers.

#### Acceptance Criteria

1. WHEN a Student views the playlists section, THE Playlist_System SHALL query all playlists where Access_Type is FREE_FOR_ALL
2. WHEN a Student views the playlists section, THE Playlist_System SHALL query all playlists where Access_Type is FREE_FOR_ENROLLED AND the Student is member of any selected Group
3. WHEN a Student views the playlists section, THE Playlist_System SHALL query all playlists where Access_Type is PAID_FOR_GUESTS_FREE_FOR_ENROLLED AND the Student is member of any selected Group
4. WHEN a Student views the playlists section, THE Playlist_System SHALL query playlist_unlocks collection for playlists where studentId matches and include those playlists
5. WHEN displaying a paid Playlist without an Unlock_Record, THE Playlist_System SHALL show a locked indicator and price information
6. WHEN displaying a paid Playlist with an Unlock_Record, THE Playlist_System SHALL show an unlocked indicator and allow access
7. WHEN a Student opens an unlocked Playlist, THE Playlist_System SHALL lazy-load videos with pagination of 20 items per page
8. WHEN a Student attempts to open a locked Playlist, THE Playlist_System SHALL display payment instructions and prevent video access
9. THE Playlist_System SHALL use composite indexes on (teacherId, accessType) and (teacherId, accessType, selectedGroupIds) for efficient queries

### Requirement 4: Manual Unlock System

**User Story:** As a Teacher, I want to manually unlock paid playlists for students after confirming external payment, so that I can grant access to purchased content.

#### Acceptance Criteria

1. WHEN the Teacher views a paid Playlist, THE Playlist_System SHALL provide an "Unlock for Student" action
2. WHEN the Teacher initiates unlock, THE Playlist_System SHALL display a searchable list of all Students linked to the Teacher
3. WHEN the Teacher selects a Student for unlock, THE Playlist_System SHALL prompt for Payment_Confirmation method (cash, InstaPay, or other)
4. WHEN the Teacher selects a Payment_Confirmation method, THE Playlist_System SHALL provide an optional notes field
5. WHEN the Teacher confirms unlock, THE Playlist_System SHALL create a document in playlist_unlocks collection with unlockId, teacherId, playlistId, studentId, unlockedAt timestamp, paymentMethod, and notes
6. WHEN an Unlock_Record is created, THE Playlist_System SHALL make the Playlist immediately accessible to the Student
7. WHEN the Teacher views unlock history for a Playlist, THE Playlist_System SHALL display all Unlock_Records with Student names and unlock dates
8. THE Playlist_System SHALL allow the Teacher to revoke an unlock by deleting the Unlock_Record
9. WHEN an Unlock_Record is deleted, THE Playlist_System SHALL immediately remove Student access to the Playlist

### Requirement 5: Video Playback

**User Story:** As a Student, I want to stream YouTube videos within the app, so that I can watch educational content without leaving the application.

#### Acceptance Criteria

1. WHEN a Student taps a Video, THE Playlist_System SHALL launch YouTube_Player with the Video's youtubeUrl
2. WHEN YouTube_Player loads, THE Playlist_System SHALL display the video in a full-screen capable player
3. WHEN a video finishes playing, THE Playlist_System SHALL provide navigation to the next Video in the Playlist
4. THE Playlist_System SHALL display standard YouTube player controls (play, pause, seek, volume)
5. THE Playlist_System SHALL handle network errors during video loading by displaying an error message
6. THE Playlist_System SHALL handle invalid YouTube URLs by displaying an error message and preventing playback
7. WHEN the Student exits the player, THE Playlist_System SHALL return to the video list screen
8. THE Playlist_System SHALL maintain the Student's position in the playlist when navigating between videos

### Requirement 6: Navigation Integration

**User Story:** As a Teacher, I want easy access to the playlists feature from my dashboard, so that I can quickly manage my video content.

#### Acceptance Criteria

1. WHEN the Teacher_Dashboard loads, THE Playlist_System SHALL add a sixth tab labeled "Playlists" or equivalent localized text
2. WHEN the Teacher taps the Playlists_Tab, THE Playlist_System SHALL navigate to the playlists management screen
3. THE Playlist_System SHALL display the Playlists_Tab icon using a video or playlist-related icon
4. THE Playlist_System SHALL maintain the existing five tabs (Today's Sessions, Groups, Students, Analytics, More) in their current positions
5. THE Playlist_System SHALL integrate with the existing go_router navigation configuration
6. WHEN navigation occurs, THE Playlist_System SHALL preserve the Teacher's authentication state

### Requirement 7: Performance and Optimization

**User Story:** As a Developer, I want the system to minimize Firestore reads and optimize data loading, so that the app remains fast and cost-effective.

#### Acceptance Criteria

1. WHEN loading playlists, THE Playlist_System SHALL use Pagination_Cursor based on DocumentSnapshot with 20 items per page
2. WHEN loading videos, THE Playlist_System SHALL lazy-load the videos subcollection only when the Playlist is opened
3. WHEN a page is loaded, THE Playlist_System SHALL store the last DocumentSnapshot as Pagination_Cursor for the next page
4. THE Playlist_System SHALL cache playlist metadata in memory during the session to avoid redundant reads
5. THE Playlist_System SHALL cache thumbnail images on the device using Flutter's image caching mechanism
6. WHEN checking Student access, THE Playlist_System SHALL use compound queries with indexes rather than multiple separate queries
7. THE Playlist_System SHALL batch write operations when deleting playlists with multiple videos
8. THE Playlist_System SHALL implement optimistic UI updates for create, edit, and delete operations
9. WHEN network errors occur, THE Playlist_System SHALL display cached data with a staleness indicator

### Requirement 8: Architecture and State Management

**User Story:** As a Developer, I want the feature to follow Clean Architecture with Cubit state management, so that the codebase remains maintainable and testable.

#### Acceptance Criteria

1. THE Playlist_System SHALL implement a Repository layer for playlist data operations
2. THE Playlist_System SHALL implement a Remote_Data_Source layer for Firestore interactions
3. THE Playlist_System SHALL implement separate Cubit classes for playlists management and video playback
4. THE Playlist_System SHALL define domain entities for Playlist, Video, and Unlock_Record
5. THE Playlist_System SHALL implement data models with toJson and fromJson methods
6. THE Playlist_System SHALL use dependency injection via get_it for repositories and data sources
7. THE Playlist_System SHALL emit distinct state classes (Loading, Success, Error) from Cubit
8. THE Playlist_System SHALL handle errors at the Repository layer and convert them to domain-level failures
9. THE Playlist_System SHALL follow the existing naming conventions and folder structure used in the project

### Requirement 9: Data Validation and Error Handling

**User Story:** As a Teacher, I want the system to validate my input and handle errors gracefully, so that I can create playlists without encountering unexpected failures.

#### Acceptance Criteria

1. WHEN the Teacher submits a Playlist form, THE Playlist_System SHALL validate that title is non-empty and contains at most 100 characters
2. WHEN the Teacher submits a Playlist form, THE Playlist_System SHALL validate that description contains at most 500 characters
3. WHERE Access_Type requires Groups, THE Playlist_System SHALL validate that at least one Group is selected
4. WHERE Access_Type requires price, THE Playlist_System SHALL validate that price is a positive number
5. WHEN the Teacher submits a Video form, THE Playlist_System SHALL validate that youtubeUrl matches YouTube URL patterns
6. IF a Firestore write operation fails, THEN THE Playlist_System SHALL display a user-friendly error message and allow retry
7. IF a network connection is unavailable, THEN THE Playlist_System SHALL display an offline indicator and prevent write operations
8. WHEN validation fails, THE Playlist_System SHALL highlight the invalid field and display an inline error message
9. THE Playlist_System SHALL log errors to the console for debugging purposes without exposing sensitive data

### Requirement 10: Security and Access Rules

**User Story:** As a System Administrator, I want Firestore security rules to enforce access control, so that students cannot access paid content without unlocks and teachers can only manage their own playlists.

#### Acceptance Criteria

1. THE Playlist_System SHALL enforce that only the owning Teacher can read, create, update, or delete documents in teachers/{teacherId}/playlists
2. THE Playlist_System SHALL enforce that only the owning Teacher can read, create, update, or delete documents in teachers/{teacherId}/playlists/{playlistId}/videos
3. THE Playlist_System SHALL allow Students to read Playlist documents where Access_Type is FREE_FOR_ALL
4. THE Playlist_System SHALL allow Students to read Playlist documents where Access_Type is FREE_FOR_ENROLLED AND the Student is enrolled in a selected Group
5. THE Playlist_System SHALL allow Students to read Playlist documents where an Unlock_Record exists for the Student and Playlist combination
6. THE Playlist_System SHALL enforce that only Teachers can create Unlock_Record documents in playlist_unlocks
7. THE Playlist_System SHALL enforce that Students can read their own Unlock_Record documents but not others
8. THE Playlist_System SHALL validate that teacherId in playlist_unlocks matches the authenticated Teacher's UID
9. THE Playlist_System SHALL validate that studentId in playlist_unlocks references an existing Student document
10. THE Playlist_System SHALL prevent Students from writing to any playlist or video documents
