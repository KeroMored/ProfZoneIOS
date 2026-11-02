# Design Document: Authentication and Settings Improvements

## Overview

This feature modernizes the authentication flow and settings screen by introducing role-based login, teacher whitelist validation, persistent login state, and an Arabic-first settings interface with prominent logout functionality.

### Key Design Decisions

1. **Role Selection Screen**: Separate entry points for teachers and students with large visual buttons
2. **Teacher Whitelist**: Firestore-based email validation prevents unauthorized teacher access
3. **Persistent Login**: Firebase Auth + local state ensures users stay logged in
4. **Arabic Welcome Card**: Professional gradient design with teacher name personalization
5. **Prominent Logout**: Dedicated button (not buried in list) for easy sign-out

### Success Criteria

- Users can login based on role with appropriate authentication method
- Only whitelisted teachers can access teacher dashboard
- Users stay logged in across app restarts
- Settings screen displays beautiful Arabic welcome card
- Logout is easily accessible and works correctly

## Architecture

### System Components

```mermaid
graph TB
    Splash[SplashScreen]
    RoleSelect[Role Selection Screen]
    QRScanner[QR Scanner Screen]
    
    AuthCubit[Auth Cubit]
    AuthRepo[Auth Repository]
    AuthRemote[Auth Remote DataSource]
    AuthLocal[Auth Local DataSource]
    
    SettingsScreen[Settings Screen]
    SettingsCubit[Settings Cubit]
    
    FA[(Firebase Auth)]
    FS[(Firestore teachers collection)]
    Local[(Local Storage Login State)]
    
    Splash --> AuthCubit
    AuthCubit --> RoleSelect
    RoleSelect --> QRScanner
    RoleSelect --> AuthCubit
    
    AuthCubit --> AuthRepo
    AuthRepo --> AuthRemote
    AuthRepo --> AuthLocal
    
    AuthRemote --> FA
    AuthRemote --> FS
    AuthLocal --> Local
    
    SettingsScreen --> SettingsCubit
    SettingsCubit --> AuthCubit
```


### Data Flow

#### 1. App Start with Persistent Login
```mermaid
sequenceDiagram
    participant App as App Start
    participant Splash as SplashScreen
    participant AuthCubit as Auth Cubit
    participant FA as Firebase Auth
    participant FS as Firestore
    participant Router as GoRouter
    
    App->>Splash: Launch app
    Splash->>AuthCubit: checkAuthStatus()
    AuthCubit->>FA: get currentUser
    
    alt User Logged In
        FA-->>AuthCubit: FirebaseUser
        AuthCubit->>FS: fetch user profile
        FS-->>AuthCubit: UserModel
        AuthCubit->>Router: navigate to dashboard
    else Not Logged In
        FA-->>AuthCubit: null
        AuthCubit->>Router: navigate to /login
    end
```

#### 2. Teacher Login with Whitelist Check
```mermaid
sequenceDiagram
    participant UI as Role Selection Screen
    participant AuthCubit as Auth Cubit
    participant AuthRepo as Auth Repository
    participant FA as Firebase Auth
    participant FS as Firestore
    participant Router as GoRouter
    
    UI->>AuthCubit: signInWithGoogle()
    AuthCubit->>AuthRepo: signInWithGoogle()
    AuthRepo->>FA: Google Sign-In
    FA-->>AuthRepo: FirebaseUser (email)
    
    Note over AuthRepo: Whitelist Check
    
    AuthRepo->>FS: Query teachers collection
    FS->>FS: WHERE email == user.email
    
    alt Email Found (Whitelisted)
        FS-->>AuthRepo: TeacherDocument
        AuthRepo->>FS: Fetch full profile
        FS-->>AuthRepo: TeacherProfileModel
        AuthRepo-->>AuthCubit: Success(UserModel)
        AuthCubit->>UI: AuthAuthenticated
        UI->>Router: navigate to /teacher-home
    else Email Not Found
        FS-->>AuthRepo: Empty result
        AuthRepo->>FA: signOut()
        AuthRepo-->>AuthCubit: Failure("غير مصرح لك")
        AuthCubit->>UI: AuthError
        UI->>UI: Show error SnackBar
    end
```


#### 3. Student Login via QR Code
```mermaid
sequenceDiagram
    participant UI as Role Selection Screen
    participant QRScanner as QR Scanner
    participant AuthCubit as Auth Cubit
    participant AuthRepo as Auth Repository
    participant FS as Firestore
    participant Router as GoRouter
    
    UI->>QRScanner: navigate to scanner
    QRScanner->>QRScanner: Scan QR code
    QRScanner->>AuthCubit: signInWithQRCode(qrData)
    AuthCubit->>AuthRepo: signInWithQRCode(qrData)
    AuthRepo->>FS: Fetch student by QR code
    FS-->>AuthRepo: StudentProfileModel
    AuthRepo-->>AuthCubit: Success(UserModel)
    AuthCubit->>UI: AuthAuthenticated
    UI->>Router: navigate to /student-home
```

#### 4. Logout Flow
```mermaid
sequenceDiagram
    participant Settings as Settings Screen
    participant Dialog as Confirmation Dialog
    participant SettingsCubit as Settings Cubit
    participant AuthCubit as Auth Cubit
    participant FA as Firebase Auth
    participant Local as Local Storage
    participant Router as GoRouter
    
    Settings->>Dialog: Show logout confirmation
    Dialog->>SettingsCubit: logout()
    SettingsCubit->>FA: signOut()
    FA-->>SettingsCubit: Success
    SettingsCubit->>Local: Clear login state
    SettingsCubit->>AuthCubit: emit LoggedOut
    AuthCubit->>Router: navigate to /login
```

## Components and Interfaces

### 1. Role Selection Screen (NEW)

**Purpose:** Entry point for authentication with role-based login options

**File:** `lib/features/auth/presentation/screens/role_selection_screen.dart`

```dart
class RoleSelectionScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.school, size: 64),
              ),
              
              SizedBox(height: 48),
              
              // Welcome Text
              Text(
                'مرحباً بك',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              
              SizedBox(height: 8),
              
              Text(
                'منصة ملوي التعليمية',
                style: TextStyle(fontSize: 18, color: Colors.grey[600]),
              ),
              
              SizedBox(height: 64),
              
              // Student Login Button
              _buildRoleButton(
                context: context,
                label: 'تسجيل دخول كطالب',
                icon: Icons.qr_code_scanner,
                color: AppColors.secondary,
                onPressed: () => context.push('/qr-scanner'),
              ),
              
              SizedBox(height: 24),
              
              // Teacher Login Button
              _buildRoleButton(
                context: context,
                label: 'تسجيل دخول كمدرس',
                icon: Icons.person,
                color: AppColors.primary,
                onPressed: () => context.read<AuthCubit>().signInWithGoogle(),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildRoleButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: Size(double.infinity, 64),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28),
          SizedBox(width: 16),
          Text(
            label,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
```


### 2. Auth Remote DataSource (UPDATED)

**Purpose:** Add teacher whitelist validation method

**File:** `lib/features/auth/data/datasources/auth_remote_datasource.dart`

**New Method:**

```dart
abstract class AuthRemoteDataSource {
  // Existing methods...
  
  // NEW: Check if email is in teachers whitelist
  Future<bool> isTeacherWhitelisted(String email);
  
  // NEW: Fetch teacher profile after whitelist check
  Future<TeacherProfileModel?> getTeacherByEmail(String email);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;
  
  @override
  Future<bool> isTeacherWhitelisted(String email) async {
    final querySnapshot = await firestore
        .collection('teachers')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    
    return querySnapshot.docs.isNotEmpty;
  }
  
  @override
  Future<TeacherProfileModel?> getTeacherByEmail(String email) async {
    final querySnapshot = await firestore
        .collection('teachers')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    
    if (querySnapshot.docs.isEmpty) {
      return null;
    }
    
    return TeacherProfileModel.fromFirestore(querySnapshot.docs.first);
  }
}
```

### 3. Auth Repository (UPDATED)

**Purpose:** Integrate whitelist check into Google Sign-In flow

**File:** `lib/features/auth/data/repositories/auth_repository_impl.dart`

**Updated Method:**

```dart
@override
Future<({UserModel? user, Failure? failure})> signInWithGoogle() async {
  if (!await networkInfo.isConnected) {
    return (user: null, failure: const NetworkFailure('لا يوجد اتصال بالإنترنت'));
  }

  try {
    // Step 1: Google Sign-In
    final userCredential = await remoteDataSource.signInWithGoogle();
    final email = userCredential.user?.email;
    
    if (email == null) {
      await remoteDataSource.signOut();
      return (user: null, failure: const AuthFailure('فشل الحصول على البريد الإلكتروني'));
    }
    
    // Step 2: Whitelist Check
    final isWhitelisted = await remoteDataSource.isTeacherWhitelisted(email);
    
    if (!isWhitelisted) {
      await remoteDataSource.signOut();
      return (user: null, failure: const AuthFailure('غير مصرح لك بالدخول كمدرس'));
    }
    
    // Step 3: Fetch Teacher Profile
    final teacherProfile = await remoteDataSource.getTeacherByEmail(email);
    
    if (teacherProfile == null) {
      await remoteDataSource.signOut();
      return (user: null, failure: const AuthFailure('فشل تحميل بيانات المدرس'));
    }
    
    // Step 4: Convert to UserModel
    final user = UserModel(
      id: teacherProfile.id,
      email: teacherProfile.email,
      name: teacherProfile.name,
      role: UserRole.teacher,
      phoneNumber: teacherProfile.phoneNumber,
      profileImageUrl: teacherProfile.profileImageUrl,
      createdAt: teacherProfile.createdAt,
      updatedAt: DateTime.now(),
      lastLoginAt: DateTime.now(),
    );
    
    return (user: user, failure: null);
  } on AuthException catch (e) {
    await remoteDataSource.signOut();
    return (user: null, failure: AuthFailure(e.message));
  } catch (e) {
    await remoteDataSource.signOut();
    return (user: null, failure: const ServerFailure('فشل تسجيل الدخول'));
  }
}
```


### 4. Settings Screen (UPDATED)

**Purpose:** Add Arabic welcome card and prominent logout button

**File:** `lib/features/settings/presentation/screens/settings_screen.dart`

**Updated Layout:**

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('الإعدادات'),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWelcomeCard(),
          const SizedBox(height: 16),
          _buildLogoutButton(),
          const SizedBox(height: 24),
          
          _buildSectionTitle('عام'),
          _buildSettingsTile(
            icon: Icons.language,
            title: 'اللغة',
            subtitle: 'العربية',
            onTap: () => _showLanguageDialog(),
          ),
          // ... rest of settings
        ],
      ),
    ),
  );
}

Widget _buildWelcomeCard() {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.primary,
          AppColors.primary.withValues(alpha: 0.7),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.3),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              widget.user.name[0].toUpperCase(),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مرحباً بك أ/ ${widget.user.name}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.user.email,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'مدرس',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildLogoutButton() {
  return ElevatedButton.icon(
    onPressed: () => _showLogoutDialog(),
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.red[50],
      foregroundColor: Colors.red[700],
      minimumSize: const Size(double.infinity, 56),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.red[300]!),
      ),
    ),
    icon: const Icon(Icons.logout),
    label: const Text(
      'تسجيل الخروج',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

void _showLogoutDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('تسجيل الخروج'),
      content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _cubit.logout();
          },
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('تسجيل الخروج'),
        ),
      ],
    ),
  );
}
```


### 5. Splash Screen (UPDATED)

**Purpose:** Check persistent login state on app start

**File:** `lib/features/auth/presentation/screens/splash_screen.dart`

```dart
class SplashScreen extends StatefulWidget {
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    
    final authState = context.read<AuthCubit>().state;
    
    if (authState is AuthAuthenticated) {
      _navigateToDashboard(authState.user);
    } else {
      context.go('/login');
    }
  }

  void _navigateToDashboard(UserModel user) {
    if (user.role == UserRole.admin) {
      context.go('/admin-dashboard');
    } else if (user.isTeacher) {
      context.go('/teacher-home', extra: user);
    } else if (user.isStudent) {
      context.go('/student-home', extra: user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school,
              size: 100,
              color: AppColors.primary,
            ),
            const SizedBox(height: 24),
            const Text(
              'منصة ملوي التعليمية',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 48),
            CircularProgressIndicator(
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
```

### 6. App Router (UPDATED)

**Purpose:** Update routes for new role selection screen

**File:** `lib/config/routes/app_router.dart`

**Updated Routes:**

```dart
GoRoute(
  path: '/login',
  name: 'login',
  builder: (context, state) => const RoleSelectionScreen(),  // Changed
),

// Keep existing QR scanner route
GoRoute(
  path: '/qr-scanner',
  name: 'qrScanner',
  builder: (context, state) => const QRScannerScreen(),
),
```

## Data Models

### UserModel (EXISTING - No Changes)

The existing `UserModel` already has all needed fields:
- `id`, `email`, `name`, `role`
- `phoneNumber`, `profileImageUrl`
- `createdAt`, `updatedAt`, `lastLoginAt`
- Role helpers: `isTeacher`, `isStudent`, `isAdmin`

### TeacherProfileModel (EXISTING - No Changes)

Used for whitelist validation:
- Fetched from Firestore `teachers` collection
- Contains: `id`, `email`, `name`, `phoneNumber`, etc.

## Error Handling

### Network Errors

**Strategy:** Clear error messages with retry guidance

```dart
try {
  // Auth operation
} on SocketException {
  return (user: null, failure: const NetworkFailure('خطأ في الاتصال. يرجى التحقق من الإنترنت'));
} on TimeoutException {
  return (user: null, failure: const NetworkFailure('انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى'));
}
```

### Authentication Errors

**Strategy:** User-friendly Arabic messages

```dart
// Google Sign-In cancelled
if (result == null) {
  return (user: null, failure: const AuthFailure('تم إلغاء تسجيل الدخول'));
}

// Whitelist check failed
if (!isWhitelisted) {
  await signOut();
  return (user: null, failure: const AuthFailure('غير مصرح لك بالدخول كمدرس'));
}

// Profile fetch failed
if (profile == null) {
  await signOut();
  return (user: null, failure: const AuthFailure('فشل تحميل بيانات المدرس'));
}
```

### Firestore Errors

**Strategy:** Graceful degradation with retry option

```dart
try {
  final isWhitelisted = await remoteDataSource.isTeacherWhitelisted(email);
} on FirebaseException catch (e) {
  return (user: null, failure: AuthFailure('خطأ في التحقق: ${e.message}'));
} catch (e) {
  return (user: null, failure: const AuthFailure('خطأ في التحقق. يرجى المحاولة مرة أخرى'));
}
```

## UI/UX Considerations

### Loading States

1. **Google Sign-In Button**: Show spinner on button during auth
2. **Whitelist Check**: Full-screen loading with "جاري التحقق..." message
3. **Splash Screen**: Always show loading indicator

### Error Display

- Use SnackBar for all errors
- Red background for errors, green for success
- Auto-dismiss after 4 seconds
- Position at bottom of screen

### Button States

- Disable buttons during loading
- Show clear visual feedback (opacity, spinner)
- Re-enable on success or error

### Navigation

- Use `go()` not `push()` for post-login navigation
- Clear navigation stack to prevent back to login
- Disable back button on dashboard screens

## Performance Considerations

### Whitelist Check Optimization

```dart
// Use limit(1) to stop after first match
final querySnapshot = await firestore
    .collection('teachers')
    .where('email', isEqualTo: email)
    .limit(1)  // Stop after first result
    .get();
```

### Caching

- Firebase Auth handles auth state persistence
- No additional caching needed for login state
- Auth state listener keeps state synchronized

### Network Calls

- Whitelist check: 1 Firestore query (~200ms)
- Profile fetch: 1 Firestore query (~200ms)
- Total: ~400ms (acceptable for login flow)

## Security Considerations

### Whitelist Validation

- Always check on server side (Firestore Security Rules)
- Client-side check is for UX only
- Sign out immediately if not whitelisted

### Firestore Security Rules

```javascript
match /teachers/{teacherId} {
  allow read: if request.auth != null && 
              request.auth.token.email == resource.data.email;
}
```

### Auth State

- Firebase Auth handles token refresh
- Tokens expire after 1 hour (auto-refreshed)
- Sign out clears all local and remote auth state

