# Requirements Document

## Introduction

This feature modernizes the authentication flow and settings screen to provide a better user experience for teachers and students. The authentication system will use role-based login screens with teacher whitelist validation, while the settings screen will display a beautiful Arabic welcome card and prominent logout functionality.

## Glossary

- **System**: The MallawiStudy mobile application
- **Teacher**: A user with teacher role who accesses the platform via Google Sign-In
- **Student**: A user with student role who accesses via QR code or student code
- **Admin**: A user with admin role who manages teachers and students
- **Whitelist**: The `teachers` collection in Firestore containing authorized teacher emails
- **Login_State**: Persistent storage of user authentication status
- **Role_Selection_Screen**: Initial screen presenting login options for different user roles
- **Welcome_Card**: Arabic greeting card in settings showing teacher name
- **SplashScreen**: Initial loading screen that checks auth status on app start

## Requirements

### Requirement 1: Role Selection Login Screen

**User Story:** As a user, I want to see clear login options based on my role, so that I can quickly access the appropriate authentication method.

#### Acceptance Criteria

1. WHEN the System starts AND the user is not logged in, THE System SHALL display the Role_Selection_Screen
2. THE Role_Selection_Screen SHALL display two large prominent buttons: "تسجيل دخول كطالب" and "تسجيل دخول كمدرس"
3. WHEN the user taps "تسجيل دخول كطالب", THE System SHALL navigate directly to the QR scanner screen
4. WHEN the user taps "تسجيل دخول كمدرس", THE System SHALL trigger Google Sign-In flow
5. THE Role_Selection_Screen SHALL display the app logo and welcome message in Arabic
6. THE buttons SHALL be visually distinct with appropriate icons (QR code for student, Google icon for teacher)

### Requirement 2: Teacher Whitelist Validation

**User Story:** As an administrator, I want only authorized teachers to access the system, so that security is maintained and unauthorized users cannot login as teachers.

#### Acceptance Criteria

1. WHEN a user completes Google Sign-In, THE System SHALL check if the user's email exists in the `teachers` collection in Firestore
2. IF the email does NOT exist in the `teachers` collection, THE System SHALL:
   - Display error message: "غير مصرح لك بالدخول كمدرس"
   - Sign out the user from Google
   - Return to Role_Selection_Screen
3. IF the email exists in the `teachers` collection, THE System SHALL:
   - Fetch the teacher's profile data from Firestore
   - Mark the user as authenticated with teacher role
   - Navigate to the teacher dashboard
4. THE whitelist check SHALL complete within 3 seconds
5. THE System SHALL handle network errors during whitelist check with message: "خطأ في التحقق. يرجى المحاولة مرة أخرى"

### Requirement 3: Persistent Login State

**User Story:** As a user, I want to stay logged in after closing the app, so that I don't have to authenticate every time I open it.

#### Acceptance Criteria

1. WHEN a user successfully logs in (teacher or student), THE System SHALL save the Login_State locally
2. WHEN the app starts, THE System SHALL check for saved Login_State in the SplashScreen
3. IF Login_State exists AND is valid, THE System SHALL:
   - Load the user's profile data
   - Navigate directly to the appropriate dashboard (teacher/student/admin)
   - Skip the Role_Selection_Screen
4. IF Login_State does NOT exist OR is invalid, THE System SHALL navigate to the Role_Selection_Screen
5. THE Login_State SHALL persist across app restarts until the user explicitly logs out
6. THE Login_State check SHALL complete within 2 seconds

### Requirement 4: Arabic Welcome Card in Settings

**User Story:** As a teacher, I want to see a personalized Arabic greeting in settings, so that I feel welcomed and can quickly identify my account.

#### Acceptance Criteria

1. WHEN a teacher navigates to the settings screen, THE System SHALL display a Welcome_Card at the top
2. THE Welcome_Card SHALL show: "مرحباً بك أ/ [Teacher Name]"
3. THE Welcome_Card SHALL include:
   - Gradient background (professional design)
   - Teacher's first letter in a circular avatar
   - Teacher's email below the name
   - Role badge showing "مدرس"
4. THE Welcome_Card SHALL have proper spacing (16px padding, 16px border radius)
5. THE Welcome_Card SHALL be visually distinct from other settings items

### Requirement 5: Prominent Logout Button

**User Story:** As a user, I want to easily find the logout option, so that I can sign out when needed without searching through menus.

#### Acceptance Criteria

1. THE settings screen SHALL display a logout button immediately after the Welcome_Card
2. THE logout button SHALL be styled as a prominent action button (not buried in a list)
3. THE logout button SHALL display: "تسجيل الخروج"
4. THE logout button SHALL use red color to indicate destructive action
5. WHEN the user taps the logout button, THE System SHALL display a confirmation dialog
6. THE logout confirmation dialog SHALL be in Arabic with title: "تسجيل الخروج" and message: "هل أنت متأكد من تسجيل الخروج؟"
7. THE dialog SHALL have two buttons: "إلغاء" and "تسجيل الخروج"
8. WHEN the user confirms logout, THE System SHALL:
   - Clear Login_State
   - Sign out from Firebase
   - Navigate to Role_Selection_Screen

### Requirement 6: Settings Screen Arabization

**User Story:** As an Arabic-speaking user, I want all settings text in Arabic, so that I can understand and navigate the settings easily.

#### Acceptance Criteria

1. ALL section titles in settings SHALL be in Arabic:
   - "General" → "عام"
   - "Notifications" → "الإشعارات"
   - "Security & Privacy" → "الأمان والخصوصية"
   - "Information" → "معلومات"
   - "Account" → "الحساب"
2. ALL setting item titles SHALL be in Arabic:
   - "Language" → "اللغة"
   - "Theme" → "المظهر"
   - "Notification Settings" → "إعدادات الإشعارات"
   - "Security" → "الأمان"
   - "Device Management" → "إدارة الأجهزة"
   - "QR Code" → "رمز الاستجابة السريعة"
   - "About" → "حول التطبيق"
   - "Support" → "الدعم الفني"
   - "Privacy Policy" → "سياسة الخصوصية"
   - "Terms of Service" → "شروط الاستخدام"
   - "Delete Account" → "حذف الحساب"
3. ALL dialog text SHALL be in Arabic (language selection, theme selection, delete account confirmation)
4. THE existing English text SHALL be completely replaced (not shown alongside Arabic)

### Requirement 7: Student Login Simplification

**User Story:** As a student, I want a simple login process via QR code, so that I can quickly access my account without complex credentials.

#### Acceptance Criteria

1. WHEN a student taps "تسجيل دخول كطالب", THE System SHALL navigate directly to the QR scanner screen
2. THE QR scanner SHALL authenticate the student without additional steps
3. THE student login flow SHALL NOT require email or password input
4. THE System SHALL support alternative student code login as a secondary option (accessed from QR scanner screen)
5. WHEN student login succeeds, THE System SHALL save Login_State and navigate to student dashboard

### Requirement 8: Auth State Listener Integration

**User Story:** As a system, I want to properly handle Firebase auth state changes, so that authentication state is synchronized across all screens.

#### Acceptance Criteria

1. THE AuthCubit SHALL listen to Firebase auth state changes
2. WHEN Firebase auth state changes to signed out, THE System SHALL:
   - Clear Login_State
   - Update all auth-dependent screens
   - Navigate to Role_Selection_Screen if user is currently logged in
3. WHEN Firebase auth state changes to signed in, THE System SHALL:
   - Validate the user (whitelist check for teachers)
   - Fetch user profile
   - Update Login_State
4. THE auth state listener SHALL be active throughout the app lifecycle

### Requirement 9: Error Handling and User Feedback

**User Story:** As a user, I want clear error messages when authentication fails, so that I understand what went wrong and how to fix it.

#### Acceptance Criteria

1. WHEN Google Sign-In is cancelled by user, THE System SHALL display: "تم إلغاء تسجيل الدخول"
2. WHEN Google Sign-In fails due to network error, THE System SHALL display: "خطأ في الاتصال. يرجى التحقق من الإنترنت"
3. WHEN teacher whitelist check fails, THE System SHALL display: "غير مصرح لك بالدخول كمدرس"
4. WHEN QR code is invalid or expired, THE System SHALL display: "رمز QR غير صالح"
5. ALL error messages SHALL be displayed using SnackBar at the bottom of the screen
6. THE SnackBar SHALL auto-dismiss after 4 seconds
7. THE SnackBar SHALL use red background for errors and green for success

### Requirement 10: Loading States

**User Story:** As a user, I want to see loading indicators during authentication, so that I know the system is processing my request.

#### Acceptance Criteria

1. WHEN Google Sign-In is in progress, THE System SHALL display a loading indicator on the login button
2. WHEN whitelist check is in progress, THE System SHALL display a full-screen loading indicator with message: "جاري التحقق..."
3. WHEN fetching user profile, THE System SHALL display a loading indicator
4. THE SplashScreen SHALL display a loading indicator while checking Login_State
5. ALL loading indicators SHALL use the app's primary color
6. THE login button SHALL be disabled during loading

### Requirement 11: Navigation Flow Consistency

**User Story:** As a user, I want consistent navigation behavior, so that I always know where I'll end up after authentication.

#### Acceptance Criteria

1. AFTER successful teacher login, THE System SHALL navigate to: `/teacher-home` with teacher data
2. AFTER successful student login, THE System SHALL navigate to: `/student-home` with student data
3. AFTER successful admin login, THE System SHALL navigate to: `/admin-dashboard`
4. AFTER logout, THE System SHALL navigate to: `/login` (Role_Selection_Screen)
5. THE back button SHALL be disabled on dashboard screens (prevent back to login)
6. THE navigation SHALL use GoRouter's `go()` method (not `push()`) to replace navigation stack

### Requirement 12: Settings Screen Layout Optimization

**User Story:** As a user, I want the settings screen to be well-organized and easy to navigate, so that I can quickly find what I need.

#### Acceptance Criteria

1. THE settings screen layout SHALL follow this order:
   - Welcome_Card (top)
   - Logout button (immediately after card)
   - General section
   - Notifications section
   - Security & Privacy section
   - Information section
   - Account section (Delete Account at bottom)
2. EACH section SHALL have a header with gray text
3. EACH settings item SHALL be a Card with elevation and border radius
4. THE items SHALL have consistent spacing (8px between items, 24px between sections)
5. THE screen SHALL be scrollable to accommodate all content
6. THE Delete Account button SHALL remain at the bottom (different styling from Logout)

