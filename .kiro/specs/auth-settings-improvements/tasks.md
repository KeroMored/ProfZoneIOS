# Implementation Plan: Authentication and Settings Improvements

## Overview

This implementation modernizes the authentication flow with role-based login, teacher whitelist validation, persistent login state, and an Arabic-first settings interface. The plan follows an incremental approach, building from authentication data layer through UI components to complete integration.

## Tasks

- [x] 1. Create Role Selection Screen
  - Create `lib/features/auth/presentation/screens/role_selection_screen.dart`
  - Implement two large prominent buttons: "تسجيل دخول كطالب" and "تسجيل دخول كمدرس"
  - Add app logo, welcome text "مرحباً بك", subtitle "منصة ملوي التعليمية"
  - Student button navigates to `/qr-scanner`
  - Teacher button triggers `context.read<AuthCubit>().signInWithGoogle()`
  - Use `ElevatedButton` with custom styling (64px height, 16px border radius, icons)
  - Gradient background for student button (secondary color), solid for teacher button (primary)
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6_

- [x] 2. Add Teacher Whitelist Validation to Auth Remote DataSource
  - [x] 2.1 Add whitelist check methods to interface
    - Update `lib/features/auth/data/datasources/auth_remote_datasource.dart`
    - Add method: `Future<bool> isTeacherWhitelisted(String email)`
    - Add method: `Future<TeacherProfileModel?> getTeacherByEmail(String email)`
    - _Requirements: 2.1_

  - [x] 2.2 Implement whitelist check methods
    - Query Firestore `teachers` collection WHERE `email == userEmail`
    - Use `.limit(1)` for performance optimization
    - Return `true` if document exists, `false` otherwise
    - `getTeacherByEmail` returns `TeacherProfileModel` or `null`
    - _Requirements: 2.1, 2.4_

- [ ] 3. Update Auth Repository for Whitelist Validation
  - [x] 3.1 Update signInWithGoogle method
    - Update `lib/features/auth/data/repositories/auth_repository_impl.dart`
    - After Google Sign-In success, call `isTeacherWhitelisted(email)`
    - If NOT whitelisted: sign out and return `AuthFailure('غير مصرح لك بالدخول كمدرس')`
    - If whitelisted: call `getTeacherByEmail(email)` to fetch profile
    - If profile fetch fails: sign out and return `AuthFailure('فشل تحميل بيانات المدرس')`
    - Convert `TeacherProfileModel` to `UserModel` with `UserRole.teacher`
    - _Requirements: 2.1, 2.2, 2.3, 2.5_

  - [x] 3.2 Add error handling for whitelist check
    - Catch `FirebaseException` and return user-friendly message
    - Catch network errors and return: "خطأ في التحقق. يرجى المحاولة مرة أخرى"
    - Always sign out if any step fails
    - _Requirements: 2.5, 9.2, 9.3_

- [x] 4. Update Splash Screen for Persistent Login
  - [x] 4.1 Update SplashScreen to check auth state
    - Update `lib/features/auth/presentation/screens/splash_screen.dart`
    - In `initState`, call `context.read<AuthCubit>().checkAuthStatus()`
    - Wait 2 seconds with loading indicator
    - Check `AuthCubit` state after delay
    - _Requirements: 3.2, 3.3, 3.6_

  - [x] 4.2 Implement navigation based on auth state
    - If `AuthAuthenticated`: navigate to appropriate dashboard based on role
    - If `AuthUnauthenticated` or `AuthInitial`: navigate to `/login`
    - Use `context.go()` not `context.push()` to replace navigation stack
    - Admin → `/admin-dashboard`, Teacher → `/teacher-home`, Student → `/student-home`
    - _Requirements: 3.3, 3.4, 11.1, 11.2, 11.3, 11.6_

- [x] 5. Update Settings Screen with Arabic Welcome Card
  - [x] 5.1 Create welcome card widget
    - Update `lib/features/settings/presentation/screens/settings_screen.dart`
    - Replace existing `_buildProfileCard()` with `_buildWelcomeCard()`
    - Display: "مرحباً بك أ/ ${widget.user.name}"
    - Use `Container` with `LinearGradient` (primary color to 70% opacity)
    - Add circular avatar with first letter of name (white background)
    - Show email below name with 90% white opacity
    - Add role badge: "مدرس" with semi-transparent white background
    - Add box shadow for depth (12px blur, 4px offset, 30% opacity)
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_

  - [x] 5.2 Create prominent logout button
    - Add `_buildLogoutButton()` method after welcome card
    - Use `ElevatedButton.icon` with logout icon
    - Style: red[50] background, red[700] foreground, red[300] border
    - Button text: "تسجيل الخروج"
    - Full width (double.infinity), 56px height
    - onPressed triggers `_showLogoutDialog()`
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

  - [x] 5.3 Update logout dialog to Arabic
    - Update `_showLogoutDialog()` method
    - Title: "تسجيل الخروج"
    - Content: "هل أنت متأكد من تسجيل الخروج؟"
    - Buttons: "إلغاء" and "تسجيل الخروج" (red color)
    - On confirm: call `_cubit.logout()`
    - _Requirements: 5.6, 5.7, 5.8_

- [x] 6. Arabize Settings Screen Text
  - [x] 6.1 Update section titles to Arabic
    - Replace "General" → "عام"
    - Replace "Notifications" → "الإشعارات"
    - Replace "Security & Privacy" → "الأمان والخصوصية"
    - Replace "Information" → "معلومات"
    - Replace "Account" → "الحساب"
    - _Requirements: 6.1_

  - [x] 6.2 Update setting item titles to Arabic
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
    - "Logout" → "تسجيل الخروج"
    - _Requirements: 6.2_

  - [x] 6.3 Update dialog text to Arabic
    - Language dialog: "اختر اللغة", options: "English", "العربية"
    - Theme dialog: "اختر المظهر", options: "فاتح", "داكن", "النظام"
    - Delete account dialog: "حذف الحساب", "هذا الإجراء دائم ولا يمكن التراجع عنه"
    - Confirm delete: "تأكيد نهائي", "اكتب DELETE للتأكيد"
    - _Requirements: 6.3_

  - [x] 6.4 Update AppBar title
    - Change AppBar title from "Settings" to "الإعدادات"
    - _Requirements: 6.4_

- [x] 7. Update App Router Configuration
  - Update `lib/config/routes/app_router.dart`
  - Change `/login` route to use `RoleSelectionScreen` instead of `LoginScreen`
  - Keep `/qr-scanner` route unchanged for student login
  - Ensure splash screen remains at `/` as initial route
  - _Requirements: 1.1, 11.4_

- [x] 8. Update Auth Cubit State Listener
  - [x] 8.1 Verify auth state listener in main.dart
    - Check `lib/main.dart` initializes `AuthCubit` with `.checkAuthStatus()`
    - Ensure auth state changes trigger navigation updates
    - _Requirements: 8.1, 8.2, 8.3, 8.4_

  - [x] 8.2 Handle sign out in auth state listener
    - When auth state changes to signed out, navigate to `/login`
    - Clear any cached user data
    - _Requirements: 8.2_

- [x] 9. Add Loading States to Authentication
  - [x] 9.1 Add loading to role selection screen
    - Show `CircularProgressIndicator` on teacher button during Google Sign-In
    - Disable button during loading
    - Use `BlocBuilder` to listen to `AuthCubit` state
    - _Requirements: 10.1, 10.6_

  - [x] 9.2 Add whitelist check loading state
    - Show full-screen loading overlay with "جاري التحقق..." during whitelist check
    - Use `AlertDialog` or custom overlay widget
    - Center `CircularProgressIndicator` with text below
    - _Requirements: 10.2, 10.5_

  - [x] 9.3 Update splash screen loading
    - Ensure splash screen shows loading indicator during auth check
    - Use app's primary color for `CircularProgressIndicator`
    - _Requirements: 10.4, 10.5_

- [x] 10. Implement Error Handling with SnackBars
  - [x] 10.1 Add error display in role selection screen
    - Use `BlocListener` to listen for `AuthError` state
    - Show `SnackBar` with error message
    - Red background for errors, auto-dismiss after 4 seconds
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7_

  - [x] 10.2 Handle specific error messages
    - Google Sign-In cancelled: "تم إلغاء تسجيل الدخول"
    - Network error: "خطأ في الاتصال. يرجى التحقق من الإنترنت"
    - Not whitelisted: "غير مصرح لك بالدخول كمدرس"
    - Profile fetch failed: "فشل تحميل بيانات المدرس"
    - _Requirements: 9.1, 9.2, 9.3_

- [x] 11. Update QR Scanner Screen for Student Login
  - Verify `lib/features/auth/presentation/screens/qr_scanner_screen.dart` works correctly
  - Ensure it calls `context.read<AuthCubit>().signInWithQRCode(qrData)`
  - Add link to student code login as alternative
  - Verify navigation to `/student-home` on success
  - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5_

- [ ] 12. Update Settings Screen Layout
  - [x] 12.1 Reorder layout components
    - Welcome card at top
    - Logout button immediately after
    - Sections follow: General, Notifications, Security, Information, Account
    - Delete Account remains at bottom with red styling
    - _Requirements: 12.1_

  - [x] 12.2 Ensure proper spacing
    - 16px padding around screen
    - 16px between welcome card and logout button
    - 24px between sections
    - 8px between items in same section
    - _Requirements: 12.4_

  - [x] 12.3 Verify card styling consistency
    - All setting items use `Card` with elevation 1
    - Border radius 12px for cards
    - Consistent icon container styling (8px padding, 8px radius, 10% opacity background)
    - _Requirements: 12.3_

- [x] 13. Integration Testing and Validation
  - [x] 13.1 Test complete teacher login flow
    - Start app → Splash screen → Role selection
    - Tap teacher button → Google Sign-In
    - Sign in with whitelisted email → Navigate to teacher dashboard
    - Verify user stays logged in on app restart
    - _Requirements: 1, 2, 3, 11_

  - [x] 13.2 Test teacher whitelist rejection
    - Sign in with non-whitelisted email
    - Verify error message: "غير مصرح لك بالدخول كمدرس"
    - Verify user is signed out and returned to role selection
    - _Requirements: 2.2_

  - [x] 13.3 Test student login flow
    - Tap student button → QR scanner opens
    - Scan valid QR code → Navigate to student dashboard
    - Verify persistent login on app restart
    - _Requirements: 7_

  - [x] 13.4 Test settings screen
    - Navigate to settings
    - Verify welcome card displays teacher name correctly
    - Verify all text is in Arabic
    - Tap logout → confirm → verify navigation to role selection
    - _Requirements: 4, 5, 6, 12_

  - [x] 13.5 Test error scenarios
    - Test with no internet connection
    - Test with cancelled Google Sign-In
    - Test with Firestore timeout
    - Verify appropriate error messages displayed
    - _Requirements: 9_

- [x] 14. Final Polish and Edge Cases
  - [x] 14.1 Handle back button behavior
    - Disable back button on dashboard screens (use `PopScope` or `WillPopScope`)
    - Allow back button on settings to return to dashboard
    - _Requirements: 11.5_

  - [x] 14.2 Add logout success feedback
    - Show green SnackBar: "تم تسجيل الخروج بنجاح" after logout
    - _Requirements: 9.7_

  - [x] 14.3 Optimize performance
    - Ensure whitelist check completes within 3 seconds
    - Verify splash screen auth check completes within 2 seconds
    - Test with slow network connection
    - _Requirements: 2.4, 3.6_

  - [x] 14.4 Add analytics/logging (optional)
    - Log successful logins (teacher/student)
    - Log whitelist check failures
    - Log logout events

- [ ] 15. Final Checkpoint - Complete Feature Validation
  - Run app from clean state and verify entire flow
  - Test on multiple devices if possible (Android/iOS/Desktop)
  - Verify all Arabic text displays correctly with proper RTL support
  - Ensure no English text remains in settings screen
  - Test persistent login across multiple app restarts
  - Verify whitelist validation works correctly
  - Check error handling for all edge cases
  - Ask the user if questions arise

## Notes

- All tasks reference specific requirements for traceability
- Arabic text must be used throughout for consistency with existing app
- Use existing app patterns: BLoC for state management, GoRouter for navigation, Clean Architecture structure
- Whitelist check uses Firestore `teachers` collection with email matching
- Persistent login relies on Firebase Auth's built-in state persistence
- The role selection screen replaces the existing login screen completely
- Settings screen modifications preserve existing functionality while adding new features

