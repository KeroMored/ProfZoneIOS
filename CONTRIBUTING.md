# Contributing to ProfZone

## Development Guidelines

### Code Quality Standards

This is a **production-ready** project. All code must meet the following standards:

#### ✅ DO
- Write clean, readable, maintainable code
- Follow SOLID principles
- Use const constructors wherever possible
- Implement proper error handling
- Use dependency injection (GetIt)
- Write descriptive variable and function names
- Keep files small and focused (max 250 lines per file)
- Use Equatable for all models and states
- Implement proper state management with Cubit
- Add proper documentation for complex logic

#### ❌ DON'T
- Leave TODO comments
- Write fake/placeholder code
- Skip error handling
- Hardcode values
- Create giant files
- Nest widgets too deeply
- Ignore lint warnings
- Commit commented-out code
- Use print() for logging (use AppLogger instead)

### File Organization

#### Feature Structure
```
feature_name/
├── data/
│   ├── datasources/
│   │   ├── feature_remote_datasource.dart
│   │   └── feature_local_datasource.dart
│   ├── models/
│   │   └── feature_model.dart
│   └── repositories/
│       └── feature_repository_impl.dart
└── presentation/
    ├── cubit/
    │   ├── feature_cubit.dart
    │   └── feature_state.dart
    ├── screens/
    │   └── feature_screen.dart
    └── widgets/
        ├── widget_1.dart
        └── widget_2.dart
```

### Naming Conventions

#### Files
- `snake_case` for file names
- Suffix with purpose: `_screen.dart`, `_cubit.dart`, `_model.dart`
- Example: `student_list_screen.dart`

#### Classes
- `PascalCase` for class names
- Suffix with type: `Screen`, `Cubit`, `State`, `Model`
- Example: `StudentListScreen`, `StudentListCubit`

#### Variables
- `camelCase` for variables
- Descriptive names
- Example: `studentList`, `isLoading`

#### Constants
- `camelCase` for const variables
- ALL_CAPS for static const
- Example: `const defaultPageSize = 20;`

### State Management Pattern

```dart
// 1. Define States
abstract class FeatureState extends Equatable {
  const FeatureState();
  
  @override
  List<Object?> get props => [];
}

class FeatureInitial extends FeatureState {}

class FeatureLoading extends FeatureState {}

class FeatureSuccess extends FeatureState {
  final Data data;
  
  const FeatureSuccess(this.data);
  
  @override
  List<Object?> get props => [data];
}

class FeatureError extends FeatureState {
  final String message;
  
  const FeatureError(this.message);
  
  @override
  List<Object?> get props => [message];
}

// 2. Create Cubit
class FeatureCubit extends Cubit<FeatureState> {
  final FeatureRepository repository;
  
  FeatureCubit({required this.repository}) : super(FeatureInitial());
  
  Future<void> loadData() async {
    emit(FeatureLoading());
    
    final result = await repository.getData();
    
    if (result.failure != null) {
      emit(FeatureError(result.failure!.message));
    } else if (result.data != null) {
      emit(FeatureSuccess(result.data!));
    }
  }
}

// 3. Use in UI
BlocBuilder<FeatureCubit, FeatureState>(
  builder: (context, state) {
    if (state is FeatureLoading) {
      return const LoadingWidget();
    } else if (state is FeatureError) {
      return ErrorDisplayWidget(message: state.message);
    } else if (state is FeatureSuccess) {
      return DataWidget(data: state.data);
    }
    return const SizedBox.shrink();
  },
)
```

### Repository Pattern

```dart
abstract class FeatureRepository {
  Future<({Data? data, Failure? failure})> getData();
}

class FeatureRepositoryImpl implements FeatureRepository {
  final FeatureRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  
  FeatureRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });
  
  @override
  Future<({Data? data, Failure? failure})> getData() async {
    if (!await networkInfo.isConnected) {
      return (
        data: null,
        failure: const NetworkFailure('No internet connection')
      );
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
}
```

### Widget Guidelines

#### Keep Widgets Small
```dart
// ❌ BAD - Too much in one widget
class BadScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 200 lines of nested widgets...
        ],
      ),
    );
  }
}

// ✅ GOOD - Extracted widgets
class GoodScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const HeaderWidget(),
          const ContentWidget(),
          const FooterWidget(),
        ],
      ),
    );
  }
}
```

#### Use Const Constructors
```dart
// ❌ BAD
return Text('Hello');

// ✅ GOOD
return const Text('Hello');
```

### Error Handling

```dart
// Always handle errors properly
try {
  final result = await someOperation();
  return (data: result, failure: null);
} on SpecificException catch (e) {
  AppLogger.error('Specific error occurred', e);
  return (data: null, failure: SpecificFailure(e.message));
} catch (e, stackTrace) {
  AppLogger.error('Unexpected error', e, stackTrace);
  return (data: null, failure: ServerFailure(e.toString()));
}
```

### Logging

```dart
// Use AppLogger instead of print()
AppLogger.debug('Debug message');
AppLogger.info('Info message');
AppLogger.warning('Warning message');
AppLogger.error('Error message', error, stackTrace);
```

### Firebase Operations

#### Pagination
```dart
Future<List<Model>> getPaginatedData({
  required int pageSize,
  DocumentSnapshot? lastDocument,
}) async {
  Query query = collection
      .orderBy('createdAt', descending: true)
      .limit(pageSize);
  
  if (lastDocument != null) {
    query = query.startAfterDocument(lastDocument);
  }
  
  final snapshot = await query.get();
  return snapshot.docs.map((doc) => Model.fromFirestore(doc)).toList();
}
```

#### Batch Operations
```dart
Future<void> batchUpdate(List<Data> items) async {
  final batch = firestore.batch();
  
  for (final item in items) {
    final docRef = collection.doc(item.id);
    batch.update(docRef, item.toFirestore());
  }
  
  await batch.commit();
}
```

### Testing Guidelines

#### Unit Tests
```dart
void main() {
  group('FeatureCubit', () {
    late FeatureCubit cubit;
    late MockRepository repository;
    
    setUp(() {
      repository = MockRepository();
      cubit = FeatureCubit(repository: repository);
    });
    
    tearDown(() {
      cubit.close();
    });
    
    test('initial state is correct', () {
      expect(cubit.state, FeatureInitial());
    });
    
    test('emits loading and success on successful load', () async {
      when(() => repository.getData())
          .thenAnswer((_) async => (data: mockData, failure: null));
      
      expectLater(
        cubit.stream,
        emitsInOrder([
          FeatureLoading(),
          FeatureSuccess(mockData),
        ]),
      );
      
      await cubit.loadData();
    });
  });
}
```

### Git Workflow

#### Branch Naming
- `feature/feature-name` - New features
- `fix/bug-description` - Bug fixes
- `refactor/component-name` - Code refactoring
- `docs/documentation-update` - Documentation

#### Commit Messages
```
feat: Add student attendance feature
fix: Resolve login authentication issue
refactor: Improve repository error handling
docs: Update API contracts documentation
style: Format code according to guidelines
test: Add unit tests for auth cubit
```

#### Before Committing
1. Run `flutter analyze` - No issues
2. Run `flutter test` - All tests pass
3. Check for lint warnings
4. Remove unused imports
5. Format code: `dart format .`

### Performance Optimization

#### Images
```dart
// Use CachedNetworkImage
CachedNetworkImage(
  imageUrl: imageUrl,
  placeholder: (context, url) => const ShimmerWidget(),
  errorWidget: (context, url, error) => const ErrorIcon(),
  fit: BoxFit.cover,
  memCacheHeight: 500,
  memCacheWidth: 500,
)
```

#### Lists
```dart
// Use ListView.builder for long lists
ListView.builder(
  itemCount: items.length,
  itemBuilder: (context, index) {
    return ItemWidget(item: items[index]);
  },
)

// Implement pagination
if (index == items.length - 1) {
  loadMoreItems();
}
```

### Security Checklist

- [ ] Input validation on all forms
- [ ] Proper error messages (no sensitive data)
- [ ] Role-based access control
- [ ] Secure Firebase rules
- [ ] No hardcoded credentials
- [ ] HTTPS only for API calls
- [ ] Proper authentication checks

### Code Review Checklist

- [ ] Follows architecture guidelines
- [ ] No lint warnings
- [ ] Proper error handling
- [ ] Uses const constructors
- [ ] Files are small and focused
- [ ] Descriptive names used
- [ ] No TODO comments
- [ ] Tests added/updated
- [ ] Documentation updated
- [ ] Performance optimized

### Questions?

For any questions or clarifications, please reach out to the team lead.
