# ProfZone - Architecture Documentation

## Overview

ProfZone follows Clean Architecture principles with a focus on:
- Separation of concerns
- Scalability
- Maintainability
- Testability
- Production-ready code

## Architecture Layers

### 1. Presentation Layer
Handles UI and user interactions.

**Components:**
- **Screens**: Full-page views
- **Widgets**: Reusable UI components
- **Cubit**: State management using flutter_bloc
- **States**: Defines all possible UI states

**Rules:**
- No business logic in widgets
- Use const constructors wherever possible
- Keep screens under 250 lines
- Extract large widgets into separate files

### 2. Data Layer
Manages data sources and repositories.

**Components:**
- **Models**: Data structures with Firestore serialization
- **Data Sources**: Remote (Firebase) and Local (Isar)
- **Repositories**: Implements business logic and data orchestration

**Rules:**
- Models are immutable (use Equatable)
- Repository pattern for all data operations
- Handle errors at repository level
- Return structured results with failures

### 3. Core Layer
Shared utilities and configurations.

**Components:**
- **Constants**: App-wide constants
- **DI**: Dependency injection setup (GetIt)
- **Errors**: Exception and Failure classes
- **Network**: Network info and connectivity
- **Services**: Core services (Isar, etc.)
- **Theme**: Material 3 theme configuration
- **Utils**: Helper functions and extensions
- **Widgets**: Shared reusable widgets

## State Management

### Cubit Pattern

We use **Cubit** from flutter_bloc for state management:

```dart
// State Definition
abstract class FeatureState extends Equatable {}

class FeatureInitial extends FeatureState {}
class FeatureLoading extends FeatureState {}
class FeatureSuccess extends FeatureState {
  final Data data;
  FeatureSuccess(this.data);
}
class FeatureError extends FeatureState {
  final String message;
  FeatureError(this.message);
}

// Cubit
class FeatureCubit extends Cubit<FeatureState> {
  final FeatureRepository repository;
  
  FeatureCubit({required this.repository}) : super(FeatureInitial());
  
  Future<void> loadData() async {
    emit(FeatureLoading());
    final result = await repository.getData();
    
    if (result.failure != null) {
      emit(FeatureError(result.failure!.message));
    } else {
      emit(FeatureSuccess(result.data!));
    }
  }
}
```

## Dependency Injection

Using **GetIt** for dependency injection:

```dart
// Register dependencies
void setupFeatureDI() {
  // Data Source
  getIt.registerLazySingleton<FeatureRemoteDataSource>(
    () => FeatureRemoteDataSourceImpl(
      firestore: getIt(),
      storage: getIt(),
    ),
  );
  
  // Repository
  getIt.registerLazySingleton<FeatureRepository>(
    () => FeatureRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );
}
```

## Data Flow

```
┌─────────────────┐
│   UI (Widget)   │
└────────┬────────┘
         │
         ▼
   ┌─────────┐
   │  Cubit  │
   └────┬────┘
        │
        ▼
  ┌──────────────┐
  │  Repository  │
  └──────┬───────┘
         │
    ┌────┴────┐
    │         │
    ▼         ▼
┌────────┐ ┌────────┐
│ Remote │ │ Local  │
│  Data  │ │  Data  │
│ Source │ │ Source │
└────────┘ └────────┘
```

## Error Handling

### Exception Types
```dart
- ServerException: Firebase/API errors
- CacheException: Local storage errors
- NetworkException: Connectivity errors
- AuthException: Authentication errors
- ValidationException: Input validation errors
- PermissionException: Permission errors
```

### Failure Types
```dart
- ServerFailure: Maps from ServerException
- CacheFailure: Maps from CacheException
- NetworkFailure: Maps from NetworkException
- AuthFailure: Maps from AuthException
- ValidationFailure: Maps from ValidationException
- PermissionFailure: Maps from PermissionException
```

### Repository Pattern
```dart
Future<({Data? data, Failure? failure})> getData() async {
  if (!await networkInfo.isConnected) {
    return (data: null, failure: NetworkFailure('No internet'));
  }
  
  try {
    final data = await remoteDataSource.getData();
    return (data: data, failure: null);
  } on ServerException catch (e) {
    return (data: null, failure: ServerFailure(e.message));
  } catch (e) {
    return (data: null, failure: ServerFailure(e.toString()));
  }
}
```

## Offline Support

### Isar Database
Used for offline-first features (especially attendance):

```dart
@collection
class AttendanceLocal {
  Id id = Isar.autoIncrement;
  
  late String studentId;
  late DateTime date;
  late String status;
  late bool synced;
}
```

### Sync Strategy
1. Save data locally immediately
2. Queue for sync when online
3. Retry failed syncs
4. Conflict resolution (last-write-wins)

## Firebase Integration

### Firestore Collections

- `users`: User profiles
- `students`: Student data
- `teachers`: Teacher data
- `admins`: Admin data
- `parents`: Parent data
- `courses`: Course information
- `attendance`: Attendance records
- `exams`: Exam data
- `grades`: Student grades
- `notifications`: Push notifications
- `messages`: Chat messages

### Storage Structure

```
/profile_images/{userId}/
/course_images/{courseId}/
/exam_files/{examId}/
/assignments/{assignmentId}/
```

## Performance Optimization

### Pagination
```dart
Query query = collection
    .orderBy('createdAt', descending: true)
    .limit(pageSize);

if (lastDocument != null) {
  query = query.startAfterDocument(lastDocument);
}
```

### Image Optimization
- Compress images before upload
- Use cached_network_image for caching
- Lazy load images in lists
- Target size: 1920x1080 at 85% quality

### List Optimization
- Use ListView.builder for long lists
- Implement pagination
- Lazy loading
- Shimmer loading states

## Testing Strategy

### Unit Tests
- Test Cubits with mock repositories
- Test repositories with mock data sources
- Test utilities and helpers

### Widget Tests
- Test individual widgets
- Test user interactions
- Test state transitions

### Integration Tests
- Test complete user flows
- Test Firebase integration
- Test offline functionality

## Code Standards

### File Naming
- Use snake_case: `my_feature_screen.dart`
- Suffix with type: `_cubit.dart`, `_state.dart`, `_repository.dart`

### Class Naming
- Use PascalCase: `MyFeatureScreen`
- Suffix with type: `Cubit`, `State`, `Repository`

### Variable Naming
- Use camelCase: `myVariable`
- Use descriptive names
- Avoid abbreviations

### Code Organization
```dart
// 1. Imports
import 'package:flutter/material.dart';
import 'external_package.dart';
import 'internal_import.dart';

// 2. Class definition
class MyWidget extends StatelessWidget {
  // 3. Final fields
  final String title;
  
  // 4. Constructor
  const MyWidget({super.key, required this.title});
  
  // 5. Overrides
  @override
  Widget build(BuildContext context) {
    return Container();
  }
  
  // 6. Private methods
  void _privateMethod() {}
}
```

## Security

### Authentication
- Email/Password with Firebase Auth
- Role-based access control
- Token validation

### Firestore Rules
- User-based read/write rules
- Role-based permissions
- Field-level validation

### Data Validation
- Client-side validation
- Server-side validation
- Input sanitization

## Monitoring

### Analytics
- Track user events with Firebase Analytics
- Track screen views
- Track feature usage

### Crashlytics
- Automatic crash reporting
- Custom error logging
- Performance monitoring

## Future Improvements

1. **Multi-language Support**: Add localization
2. **Dark Mode**: Implement dark theme
3. **Biometric Auth**: Add fingerprint/face login
4. **Real-time Updates**: Add Firestore listeners
5. **Push Notifications**: Implement FCM
6. **Export Features**: PDF/Excel exports
7. **Advanced Analytics**: Custom dashboards
