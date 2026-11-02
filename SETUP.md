# ProfZone - Setup Guide

## Prerequisites

Before you begin, ensure you have the following installed:

- Flutter SDK 3.10.7 or higher
- Dart SDK
- Android Studio or VS Code with Flutter extensions
- Git
- Firebase CLI (optional, for Firebase configuration)

## Installation Steps

### 1. Clone the Repository

```bash
git clone <repository-url>
cd mallawistudy
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Firebase Setup

#### Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project named "ProfZone"
3. Enable the following services:
   - Authentication (Email/Password)
   - Cloud Firestore
   - Firebase Storage
   - Cloud Messaging
   - Analytics
   - Crashlytics

#### Configure Firebase for Android

1. Register your Android app in Firebase Console
2. Download `google-services.json`
3. Place it in `android/app/`
4. Update `android/app/build.gradle.kts` if needed

#### Configure Firebase for iOS

1. Register your iOS app in Firebase Console
2. Download `GoogleService-Info.plist`
3. Place it in `ios/Runner/`

#### Update Firebase Options

Update `lib/config/firebase_options.dart` with your Firebase project credentials:

```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'YOUR_ANDROID_API_KEY',
  appId: 'YOUR_ANDROID_APP_ID',
  messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
  projectId: 'YOUR_PROJECT_ID',
  storageBucket: 'YOUR_STORAGE_BUCKET',
);
```

### 4. Firestore Security Rules

Set up the following security rules in Firebase Console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId;
    }
    
    // Students collection
    match /students/{studentId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.role in ['admin', 'teacher'];
    }
    
    // Teachers collection
    match /teachers/{teacherId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.role == 'admin';
    }
    
    // Attendance collection
    match /attendance/{attendanceId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.role in ['admin', 'teacher'];
    }
    
    // Courses collection
    match /courses/{courseId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.role in ['admin', 'teacher'];
    }
  }
}
```

### 5. Storage Security Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_images/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId;
    }
    
    match /course_images/{courseId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.role in ['admin', 'teacher'];
    }
  }
}
```

### 6. Create Initial Admin User

Use Firebase Console to:

1. Go to Authentication
2. Add a user with email and password
3. Go to Firestore
4. Create a document in `users` collection:

```json
{
  "email": "admin@mallawistudy.com",
  "name": "Admin User",
  "role": "admin",
  "isActive": true,
  "createdAt": <current_timestamp>,
  "updatedAt": <current_timestamp>
}
```

### 7. Run the App

```bash
# For Android
flutter run

# For iOS
flutter run -d ios

# For specific device
flutter run -d <device-id>
```

## Development Commands

### Code Generation

```bash
# Run code generation for Isar
flutter pub run build_runner build --delete-conflicting-outputs

# Watch for changes
flutter pub run build_runner watch
```

### Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage
```

### Build

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## Project Structure

```
lib/
├── config/              # App-wide configurations
│   ├── firebase_options.dart
│   └── routes/
│       └── app_router.dart
├── core/                # Core utilities and shared code
│   ├── constants/       # App constants
│   ├── di/              # Dependency injection setup
│   ├── errors/          # Error handling
│   ├── network/         # Network utilities
│   ├── services/        # Core services
│   ├── theme/           # App theme
│   ├── utils/           # Helper utilities
│   └── widgets/         # Reusable widgets
├── features/            # Feature modules
│   └── auth/            # Authentication feature
│       ├── data/
│       │   ├── datasources/
│       │   ├── models/
│       │   └── repositories/
│       └── presentation/
│           ├── cubit/
│           ├── screens/
│           └── widgets/
└── main.dart
```

## Troubleshooting

### Issue: Firebase not initialized

**Solution:** Ensure Firebase is properly configured and `firebase_options.dart` has correct credentials.

### Issue: Build fails

**Solution:** 
1. Run `flutter clean`
2. Run `flutter pub get`
3. Rebuild the project

### Issue: Hot reload not working

**Solution:** 
1. Stop the app
2. Run `flutter clean`
3. Restart the app

## Next Steps

1. Configure Firebase completely
2. Test authentication flow
3. Start building additional features (Courses, Attendance, etc.)
4. Set up continuous integration

## Support

For issues or questions, contact the development team.
