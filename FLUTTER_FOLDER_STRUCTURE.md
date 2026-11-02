# ProfZone - Complete Flutter Folder Structure

## 🎯 Architecture Overview

**Pattern**: Feature-First Clean Architecture  
**Layers**: Presentation → Data → Core  
**Principle**: Keep files small, extract widgets, single responsibility

---

## 📁 Complete Folder Structure

```
lib/
├── main.dart                           # App entry point
│
├── config/                             # App-wide configuration
│   ├── routes/
│   │   ├── app_router.dart            # GoRouter configuration
│   │   ├── route_names.dart           # Route name constants
│   │   └── route_guards.dart          # Auth guards, permission checks
│   ├── theme/
│   │   ├── app_theme.dart             # Material 3 theme
│   │   ├── app_colors.dart            # Color palette
│   │   ├── app_text_styles.dart       # Typography
│   │   └── app_dimensions.dart        # Spacing, sizes
│   ├── localization/
│   │   ├── app_localizations.dart     # Localization delegate
│   │   ├── ar.dart                    # Arabic translations
│   │   └── en.dart                    # English translations
│   └── firebase_options.dart          # Firebase configuration
│
├── core/                               # Shared core functionality
│   ├── di/
│   │   ├── injection_container.dart   # GetIt setup
│   │   └── service_locator.dart       # Service registration
│   ├── errors/
│   │   ├── exceptions.dart            # Exception classes
│   │   └── failures.dart              # Failure classes
│   ├── network/
│   │   ├── network_info.dart          # Connectivity checker
│   │   └── api_endpoints.dart         # API constants (if any)
│   ├── services/
│   │   ├── isar_service.dart          # Local database service
│   │   ├── storage_service.dart       # Firebase Storage wrapper
│   │   ├── notification_service.dart  # FCM service
│   │   └── qr_service.dart            # QR generation/scanning
│   ├── utils/
│   │   ├── validators.dart            # Form validators
│   │   ├── formatters.dart            # Date, number formatters
│   │   ├── extensions.dart            # Dart extensions
│   │   ├── helpers.dart               # Helper functions
│   │   ├── constants.dart             # App constants
│   │   ├── image_helper.dart          # Image compression
│   │   └── logger.dart                # Logging utility
│   ├── widgets/
│   │   ├── buttons/
│   │   │   ├── primary_button.dart
│   │   │   ├── secondary_button.dart
│   │   │   ├── text_button_widget.dart
│   │   │   └── icon_button_widget.dart
│   │   ├── inputs/
│   │   │   ├── text_field_widget.dart
│   │   │   ├── password_field.dart
│   │   │   ├── search_field.dart
│   │   │   ├── date_picker_field.dart
│   │   │   └── dropdown_field.dart
│   │   ├── cards/
│   │   │   ├── base_card.dart
│   │   │   ├── info_card.dart
│   │   │   └── stat_card.dart
│   │   ├── lists/
│   │   │   ├── empty_state.dart
│   │   │   ├── error_widget.dart
│   │   │   ├── loading_widget.dart
│   │   │   └── shimmer_list.dart
│   │   ├── dialogs/
│   │   │   ├── confirmation_dialog.dart
│   │   │   ├── info_dialog.dart
│   │   │   └── custom_bottom_sheet.dart
│   │   └── misc/
│   │       ├── app_bar_widget.dart
│   │       ├── avatar_widget.dart
│   │       ├── badge_widget.dart
│   │       └── divider_widget.dart
│   └── constants/
│       ├── firestore_constants.dart   # Collection names
│       ├── storage_constants.dart     # Storage paths
│       └── app_constants.dart         # General constants
│
└── features/                           # Feature modules
    │
    ├── auth/                           # Authentication feature
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── user_model.dart
    │   │   │   └── user_model.g.dart  # Generated
    │   │   ├── datasources/
    │   │   │   ├── auth_remote_datasource.dart
    │   │   │   └── auth_local_datasource.dart
    │   │   └── repositories/
    │   │       └── auth_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── auth_cubit.dart
    │       │   └── auth_state.dart
    │       ├── screens/
    │       │   ├── splash_screen.dart
    │       │   ├── login_screen.dart
    │       │   ├── register_screen.dart
    │       │   └── forgot_password_screen.dart
    │       └── widgets/
    │           ├── login_form.dart
    │           ├── register_form.dart
    │           └── social_login_buttons.dart
    │
    ├── home/                           # Home/Dashboard feature
    │   ├── data/
    │   │   ├── models/
    │   │   │   └── dashboard_stats_model.dart
    │   │   ├── datasources/
    │   │   │   └── dashboard_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── dashboard_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── dashboard_cubit.dart
    │       │   └── dashboard_state.dart
    │       ├── screens/
    │       │   ├── home_screen.dart
    │       │   ├── teacher_dashboard_screen.dart
    │       │   └── student_dashboard_screen.dart
    │       └── widgets/
    │           ├── stats_card.dart
    │           ├── quick_actions.dart
    │           ├── recent_activities.dart
    │           └── upcoming_sessions.dart
    │
    ├── students/                       # Student management
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── student_model.dart
    │   │   │   └── student_model.g.dart
    │   │   ├── datasources/
    │   │   │   ├── student_remote_datasource.dart
    │   │   │   └── student_local_datasource.dart
    │   │   └── repositories/
    │   │       └── student_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── student_list_cubit.dart
    │       │   ├── student_list_state.dart
    │       │   ├── student_details_cubit.dart
    │       │   ├── student_details_state.dart
    │       │   ├── add_student_cubit.dart
    │       │   └── add_student_state.dart
    │       ├── screens/
    │       │   ├── students_list_screen.dart
    │       │   ├── student_details_screen.dart
    │       │   ├── add_student_screen.dart
    │       │   └── edit_student_screen.dart
    │       └── widgets/
    │           ├── student_card.dart
    │           ├── student_list_item.dart
    │           ├── student_info_section.dart
    │           ├── student_stats_widget.dart
    │           ├── student_search_bar.dart
    │           └── student_filter_sheet.dart
    │
    ├── teachers/                       # Teacher management (admin)
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── teacher_model.dart
    │   │   │   └── teacher_model.g.dart
    │   │   ├── datasources/
    │   │   │   └── teacher_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── teacher_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── teacher_list_cubit.dart
    │       │   ├── teacher_list_state.dart
    │       │   ├── teacher_details_cubit.dart
    │       │   └── teacher_details_state.dart
    │       ├── screens/
    │       │   ├── teachers_list_screen.dart
    │       │   ├── teacher_details_screen.dart
    │       │   └── teacher_profile_screen.dart
    │       └── widgets/
    │           ├── teacher_card.dart
    │           ├── teacher_stats_card.dart
    │           └── teacher_subscription_badge.dart
    │
    ├── groups/                         # Groups/Classes management
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── group_model.dart
    │   │   │   ├── group_member_model.dart
    │   │   │   └── schedule_model.dart
    │   │   ├── datasources/
    │   │   │   ├── group_remote_datasource.dart
    │   │   │   └── group_local_datasource.dart
    │   │   └── repositories/
    │   │       └── group_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── group_list_cubit.dart
    │       │   ├── group_list_state.dart
    │       │   ├── group_details_cubit.dart
    │       │   ├── group_details_state.dart
    │       │   ├── create_group_cubit.dart
    │       │   ├── create_group_state.dart
    │       │   ├── group_members_cubit.dart
    │       │   └── group_members_state.dart
    │       ├── screens/
    │       │   ├── groups_list_screen.dart
    │       │   ├── group_details_screen.dart
    │       │   ├── create_group_screen.dart
    │       │   ├── edit_group_screen.dart
    │       │   └── manage_members_screen.dart
    │       └── widgets/
    │           ├── group_card.dart
    │           ├── group_schedule_widget.dart
    │           ├── member_list_item.dart
    │           ├── add_member_sheet.dart
    │           └── group_stats_widget.dart
    │
    ├── attendance/                     # Attendance management
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── attendance_session_model.dart
    │   │   │   ├── attendance_record_model.dart
    │   │   │   └── attendance_session_local_model.dart  # Isar
    │   │   ├── datasources/
    │   │   │   ├── attendance_remote_datasource.dart
    │   │   │   └── attendance_local_datasource.dart     # Offline
    │   │   └── repositories/
    │   │       └── attendance_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── session_list_cubit.dart
    │       │   ├── session_list_state.dart
    │       │   ├── mark_attendance_cubit.dart
    │       │   ├── mark_attendance_state.dart
    │       │   ├── attendance_history_cubit.dart
    │       │   ├── attendance_history_state.dart
    │       │   ├── qr_attendance_cubit.dart
    │       │   └── qr_attendance_state.dart
    │       ├── screens/
    │       │   ├── sessions_list_screen.dart
    │       │   ├── session_details_screen.dart
    │       │   ├── mark_attendance_screen.dart
    │       │   ├── attendance_history_screen.dart
    │       │   ├── qr_scanner_screen.dart
    │       │   └── qr_display_screen.dart
    │       └── widgets/
    │           ├── session_card.dart
    │           ├── attendance_status_chip.dart
    │           ├── student_attendance_item.dart
    │           ├── attendance_summary.dart
    │           ├── qr_code_widget.dart
    │           └── attendance_calendar.dart
    │
    ├── homework/                       # Homework management
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── homework_model.dart
    │   │   │   ├── homework_submission_model.dart
    │   │   │   └── attachment_model.dart
    │   │   ├── datasources/
    │   │   │   ├── homework_remote_datasource.dart
    │   │   │   └── homework_local_datasource.dart
    │   │   └── repositories/
    │   │       └── homework_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── homework_list_cubit.dart
    │       │   ├── homework_list_state.dart
    │       │   ├── homework_details_cubit.dart
    │       │   ├── homework_details_state.dart
    │       │   ├── create_homework_cubit.dart
    │       │   ├── create_homework_state.dart
    │       │   ├── submit_homework_cubit.dart
    │       │   ├── submit_homework_state.dart
    │       │   ├── grade_homework_cubit.dart
    │       │   └── grade_homework_state.dart
    │       ├── screens/
    │       │   ├── homework_list_screen.dart
    │       │   ├── homework_details_screen.dart
    │       │   ├── create_homework_screen.dart
    │       │   ├── submit_homework_screen.dart
    │       │   ├── grade_homework_screen.dart
    │       │   └── homework_submissions_screen.dart
    │       └── widgets/
    │           ├── homework_card.dart
    │           ├── homework_status_badge.dart
    │           ├── submission_card.dart
    │           ├── attachment_list.dart
    │           ├── grading_form.dart
    │           └── homework_stats.dart
    │
    ├── payments/                       # Payment management
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── payment_model.dart
    │   │   │   └── payment_method_model.dart
    │   │   ├── datasources/
    │   │   │   └── payment_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── payment_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── payment_list_cubit.dart
    │       │   ├── payment_list_state.dart
    │       │   ├── add_payment_cubit.dart
    │       │   ├── add_payment_state.dart
    │       │   ├── payment_history_cubit.dart
    │       │   └── payment_history_state.dart
    │       ├── screens/
    │       │   ├── payments_list_screen.dart
    │       │   ├── add_payment_screen.dart
    │       │   ├── payment_details_screen.dart
    │       │   ├── payment_history_screen.dart
    │       │   └── payment_reports_screen.dart
    │       └── widgets/
    │           ├── payment_card.dart
    │           ├── payment_status_chip.dart
    │           ├── payment_form.dart
    │           ├── receipt_widget.dart
    │           └── payment_summary.dart
    │
    ├── advertisements/                 # Announcements/Ads
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── advertisement_model.dart
    │   │   │   └── advertisement_view_model.dart
    │   │   ├── datasources/
    │   │   │   └── advertisement_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── advertisement_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── advertisement_list_cubit.dart
    │       │   ├── advertisement_list_state.dart
    │       │   ├── create_ad_cubit.dart
    │       │   ├── create_ad_state.dart
    │       │   ├── ad_details_cubit.dart
    │       │   └── ad_details_state.dart
    │       ├── screens/
    │       │   ├── advertisements_screen.dart
    │       │   ├── create_advertisement_screen.dart
    │       │   ├── ad_details_screen.dart
    │       │   └── ad_analytics_screen.dart
    │       └── widgets/
    │           ├── ad_card.dart
    │           ├── ad_preview.dart
    │           ├── ad_form.dart
    │           ├── target_audience_selector.dart
    │           └── ad_stats_widget.dart
    │
    ├── notifications/                  # Notifications
    │   ├── data/
    │   │   ├── models/
    │   │   │   └── notification_model.dart
    │   │   ├── datasources/
    │   │   │   └── notification_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── notification_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── notification_list_cubit.dart
    │       │   ├── notification_list_state.dart
    │       │   ├── notification_badge_cubit.dart
    │       │   └── notification_badge_state.dart
    │       ├── screens/
    │       │   ├── notifications_screen.dart
    │       │   └── notification_details_screen.dart
    │       └── widgets/
    │           ├── notification_item.dart
    │           ├── notification_badge.dart
    │           └── notification_filter.dart
    │
    ├── subscription/                   # Teacher subscription
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── subscription_plan_model.dart
    │   │   │   └── teacher_subscription_model.dart
    │   │   ├── datasources/
    │   │   │   └── subscription_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── subscription_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── plans_cubit.dart
    │       │   ├── plans_state.dart
    │       │   ├── subscribe_cubit.dart
    │       │   ├── subscribe_state.dart
    │       │   ├── subscription_status_cubit.dart
    │       │   └── subscription_status_state.dart
    │       ├── screens/
    │       │   ├── subscription_plans_screen.dart
    │       │   ├── plan_details_screen.dart
    │       │   ├── payment_method_screen.dart
    │       │   └── subscription_history_screen.dart
    │       └── widgets/
    │           ├── plan_card.dart
    │           ├── subscription_badge.dart
    │           ├── feature_list.dart
    │           └── subscription_status_widget.dart
    │
    ├── analytics/                      # Reports & Analytics
    │   ├── data/
    │   │   ├── models/
    │   │   │   ├── analytics_model.dart
    │   │   │   └── report_model.dart
    │   │   ├── datasources/
    │   │   │   └── analytics_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── analytics_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── analytics_cubit.dart
    │       │   ├── analytics_state.dart
    │       │   ├── reports_cubit.dart
    │       │   └── reports_state.dart
    │       ├── screens/
    │       │   ├── analytics_dashboard_screen.dart
    │       │   ├── attendance_report_screen.dart
    │       │   ├── homework_report_screen.dart
    │       │   ├── payment_report_screen.dart
    │       │   └── student_report_screen.dart
    │       └── widgets/
    │           ├── chart_widget.dart
    │           ├── stat_tile.dart
    │           ├── date_range_selector.dart
    │           ├── report_card.dart
    │           └── export_button.dart
    │
    ├── profile/                        # User profile
    │   ├── data/
    │   │   ├── models/
    │   │   │   └── profile_model.dart
    │   │   ├── datasources/
    │   │   │   └── profile_remote_datasource.dart
    │   │   └── repositories/
    │   │       └── profile_repository_impl.dart
    │   └── presentation/
    │       ├── cubit/
    │       │   ├── profile_cubit.dart
    │       │   ├── profile_state.dart
    │       │   ├── edit_profile_cubit.dart
    │       │   └── edit_profile_state.dart
    │       ├── screens/
    │       │   ├── profile_screen.dart
    │       │   ├── edit_profile_screen.dart
    │       │   ├── change_password_screen.dart
    │       │   └── settings_screen.dart
    │       └── widgets/
    │           ├── profile_header.dart
    │           ├── profile_info_section.dart
    │           ├── settings_item.dart
    │           └── logout_button.dart
    │
    └── qr/                             # QR features
        ├── data/
        │   ├── models/
        │   │   └── qr_code_model.dart
        │   ├── datasources/
        │   │   └── qr_remote_datasource.dart
        │   └── repositories/
        │       └── qr_repository_impl.dart
        └── presentation/
            ├── cubit/
            │   ├── qr_generator_cubit.dart
            │   ├── qr_generator_state.dart
            │   ├── qr_scanner_cubit.dart
            │   └── qr_scanner_state.dart
            ├── screens/
            │   ├── qr_login_screen.dart
            │   ├── generate_qr_screen.dart
            │   └── scan_qr_screen.dart
            └── widgets/
                ├── qr_code_display.dart
                ├── qr_scanner_overlay.dart
                └── qr_result_dialog.dart
```

---

## 📝 Naming Conventions

### Files
```
✅ CORRECT:
- student_list_screen.dart
- add_student_cubit.dart
- student_repository_impl.dart
- attendance_remote_datasource.dart

❌ INCORRECT:
- StudentListScreen.dart (PascalCase - wrong for files)
- AddStudentCubit.dart
- student_list.dart (missing type suffix)
```

### Classes
```
✅ CORRECT:
- class StudentListScreen
- class AddStudentCubit
- class StudentRepositoryImpl
- class AttendanceRemoteDataSource

❌ INCORRECT:
- class studentListScreen (camelCase - wrong for classes)
- class Student_List_Screen (underscores - wrong)
```

### Variables
```
✅ CORRECT:
- final studentName = 'Ahmed';
- const maxStudents = 100;
- var isLoading = false;

❌ INCORRECT:
- final StudentName = 'Ahmed'; (PascalCase - wrong)
- const MAX_STUDENTS = 100; (SCREAMING_SNAKE - wrong)
```

### Constants
```
✅ CORRECT (in class):
- static const String collectionName = 'students';
- static const int pageSize = 20;

✅ CORRECT (top-level):
- const kPrimaryColor = Color(0xFF2196F3);
- const kDefaultPadding = 16.0;
```

### Private Members
```
✅ CORRECT:
- _handleLogin()
- _emailController
- _isLoading

Prefix with underscore for private members
```

---

## 📂 Folder Explanations

### 1️⃣ **config/** - App Configuration
**Purpose**: App-wide settings and configurations that rarely change.

```
config/
├── routes/           # Navigation configuration
├── theme/            # Visual theme (colors, typography)
├── localization/     # Multi-language support
└── firebase_options.dart
```

**Why Separate**:
- Centralized configuration
- Easy to find and modify
- Reusable across features
- No business logic

**When to Use**:
- App theme colors/fonts
- Route definitions
- Language translations
- Firebase setup

---

### 2️⃣ **core/** - Shared Core Functionality
**Purpose**: Reusable code used across multiple features.

```
core/
├── di/              # Dependency Injection setup
├── errors/          # Exception & Failure handling
├── network/         # Network utilities
├── services/        # Platform services (Firebase, Storage, etc.)
├── utils/           # Helper functions
├── widgets/         # Reusable UI components
└── constants/       # App-wide constants
```

**Why Core**:
- DRY principle (Don't Repeat Yourself)
- Single source of truth
- Easy to maintain
- Consistent across app

**When to Use**:
- Used in 3+ features → move to core
- Platform-specific services
- Shared UI components
- Common utilities

---

### 3️⃣ **features/** - Feature Modules
**Purpose**: Independent, self-contained features.

**Structure Pattern** (for EVERY feature):
```
feature_name/
├── data/
│   ├── models/           # Data models
│   ├── datasources/      # Data sources (remote/local)
│   └── repositories/     # Repository implementation
└── presentation/
    ├── cubit/            # State management
    ├── screens/          # Full-page views
    └── widgets/          # Feature-specific widgets
```

**Why Feature-First**:
- Easy to locate related code
- Can work on one feature independently
- Easy to delete/add features
- Clear boundaries

**Example**: `features/students/`
- All student-related code in one place
- Can be developed by one developer
- Easy to understand scope

---

### 4️⃣ **data/** Layer (Inside Feature)
**Purpose**: Data handling - fetch, store, transform.

```
data/
├── models/           # Data structures with JSON serialization
├── datasources/      # Where data comes from
└── repositories/     # Data orchestration logic
```

#### **models/**
```dart
// student_model.dart
class StudentModel {
  final String id;
  final String name;
  final String email;
  
  // fromFirestore, toFirestore, fromJson, toJson
}
```

**Purpose**: 
- Define data structure
- JSON/Firestore serialization
- Immutable data objects
- Use Equatable for comparison

**Naming**: `{entity}_model.dart`
- `student_model.dart`
- `teacher_model.dart`
- `attendance_session_model.dart`

#### **datasources/**
```dart
// Remote Data Source
abstract class StudentRemoteDataSource {
  Future<List<StudentModel>> getStudents();
  Future<StudentModel> getStudent(String id);
  Future<void> addStudent(StudentModel student);
}

// Local Data Source (Offline)
abstract class StudentLocalDataSource {
  Future<List<StudentModel>> getCachedStudents();
  Future<void> cacheStudents(List<StudentModel> students);
}
```

**Purpose**:
- Fetch data from source (Firestore, API, Isar)
- Pure data operations
- No business logic
- Throw exceptions on error

**Types**:
- `*_remote_datasource.dart` → Firebase/API
- `*_local_datasource.dart` → Isar/SharedPrefs

**Naming**: `{entity}_{type}_datasource.dart`
- `student_remote_datasource.dart`
- `student_local_datasource.dart`
- `attendance_remote_datasource.dart`

#### **repositories/**
```dart
class StudentRepositoryImpl implements StudentRepository {
  final StudentRemoteDataSource remoteDataSource;
  final StudentLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
  
  Future<({List<StudentModel> students, Failure? failure})> getStudents() async {
    // Check network
    // Try remote, fallback to local
    // Handle errors
    // Return result
  }
}
```

**Purpose**:
- Coordinate data sources
- Handle network checks
- Error handling
- Return Failure objects (not exceptions)
- Business logic for data operations

**Why Repository Pattern**:
- Single point of access
- Easy to test (mock repository)
- Swap implementations easily
- Handle offline/online logic

**Naming**: `{entity}_repository_impl.dart`
- `student_repository_impl.dart`
- `attendance_repository_impl.dart`

---

### 5️⃣ **presentation/** Layer (Inside Feature)
**Purpose**: UI and state management.

```
presentation/
├── cubit/        # State management (Cubit + States)
├── screens/      # Full-page views
└── widgets/      # Feature-specific widgets
```

#### **cubit/**
```dart
// Cubit (business logic)
class StudentListCubit extends Cubit<StudentListState> {
  final StudentRepository repository;
  
  StudentListCubit({required this.repository}) : super(StudentListInitial());
  
  Future<void> loadStudents() async {
    emit(StudentListLoading());
    
    final result = await repository.getStudents();
    
    if (result.failure != null) {
      emit(StudentListError(result.failure!.message));
    } else {
      emit(StudentListLoaded(result.students!));
    }
  }
}

// States
abstract class StudentListState extends Equatable {}
class StudentListInitial extends StudentListState {}
class StudentListLoading extends StudentListState {}
class StudentListLoaded extends StudentListState {
  final List<StudentModel> students;
  StudentListLoaded(this.students);
}
class StudentListError extends StudentListState {
  final String message;
  StudentListError(this.message);
}
```

**Purpose**:
- Manage UI state
- Handle user actions
- Call repository methods
- Emit new states

**File Structure**:
- `{feature}_cubit.dart` - Cubit class
- `{feature}_state.dart` - All states

**Naming Patterns**:
- Cubit: `{feature}_{action}_cubit.dart`
  - `student_list_cubit.dart`
  - `add_student_cubit.dart`
  - `edit_student_cubit.dart`
  
- State: `{feature}_{action}_state.dart`
  - `student_list_state.dart`
  - `add_student_state.dart`

**State Naming**:
- `Initial` - Starting state
- `Loading` - Data being fetched
- `Loaded/Success` - Data ready
- `Error` - Something went wrong

#### **screens/**
```dart
// Full-page view
class StudentsListScreen extends StatelessWidget {
  const StudentsListScreen({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      body: BlocBuilder<StudentListCubit, StudentListState>(
        builder: (context, state) {
          if (state is StudentListLoading) {
            return const LoadingWidget();
          }
          if (state is StudentListError) {
            return ErrorWidget(message: state.message);
          }
          if (state is StudentListLoaded) {
            return StudentsList(students: state.students);
          }
          return const SizedBox();
        },
      ),
    );
  }
}
```

**Purpose**:
- Full-page views
- Scaffold structure
- BlocBuilder/BlocListener
- Navigate to other screens

**Rules**:
- One screen = one file
- Max 250 lines
- Extract widgets if bigger
- Use const constructors

**Naming**: `{feature}_{type}_screen.dart`
- `students_list_screen.dart`
- `student_details_screen.dart`
- `add_student_screen.dart`

#### **widgets/**
```dart
// Feature-specific widget
class StudentCard extends StatelessWidget {
  final StudentModel student;
  final VoidCallback onTap;
  
  const StudentCard({
    super.key,
    required this.student,
    required this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: NetworkImage(student.photoURL ?? ''),
        ),
        title: Text(student.name),
        subtitle: Text(student.phone),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
  }
}
```

**Purpose**:
- Reusable within feature
- Keep screens small
- Focused responsibility
- Stateless when possible

**When to Extract**:
- Widget used 2+ times
- Widget > 50 lines
- Clear responsibility
- Makes screen cleaner

**Naming**: `{entity}_{type}.dart`
- `student_card.dart`
- `student_list_item.dart`
- `student_info_section.dart`

---

### 6️⃣ **core/widgets/** - Shared Widgets
**Purpose**: Widgets used across multiple features.

```
core/widgets/
├── buttons/          # Reusable buttons
├── inputs/           # Form inputs
├── cards/            # Card variations
├── lists/            # List utilities
├── dialogs/          # Dialogs & bottom sheets
└── misc/             # Miscellaneous
```

**Categories**:

1. **buttons/** - All button variations
   - `primary_button.dart` - Main action button
   - `secondary_button.dart` - Secondary actions
   - `text_button_widget.dart` - Text-only button
   - `icon_button_widget.dart` - Icon button

2. **inputs/** - Form inputs
   - `text_field_widget.dart` - Basic text input
   - `password_field.dart` - Password with visibility toggle
   - `search_field.dart` - Search input
   - `date_picker_field.dart` - Date selection
   - `dropdown_field.dart` - Dropdown selection

3. **cards/** - Card layouts
   - `base_card.dart` - Base card component
   - `info_card.dart` - Information display
   - `stat_card.dart` - Statistics display

4. **lists/** - List states
   - `empty_state.dart` - No data message
   - `error_widget.dart` - Error display
   - `loading_widget.dart` - Loading indicator
   - `shimmer_list.dart` - Loading shimmer

5. **dialogs/** - Modals
   - `confirmation_dialog.dart` - Confirm actions
   - `info_dialog.dart` - Show information
   - `custom_bottom_sheet.dart` - Bottom sheet

6. **misc/** - Other widgets
   - `app_bar_widget.dart` - Custom app bar
   - `avatar_widget.dart` - User avatar
   - `badge_widget.dart` - Notification badge

**Rules**:
- Use prefix to avoid name conflicts: `TextFieldWidget` not `TextField`
- Must be used in 3+ features
- Generic, not feature-specific
- Well documented

---

### 7️⃣ **core/utils/** - Helper Functions
**Purpose**: Utility functions and helpers.

```
core/utils/
├── validators.dart       # Form validation
├── formatters.dart       # Date, number formatting
├── extensions.dart       # Dart extensions
├── helpers.dart          # General helpers
├── constants.dart        # App constants
├── image_helper.dart     # Image operations
└── logger.dart           # Logging
```

**validators.dart**:
```dart
class Validators {
  static String? email(String? value) { }
  static String? phone(String? value) { }
  static String? required(String? value) { }
}
```

**formatters.dart**:
```dart
class DateFormatters {
  static String formatDate(DateTime date) { }
  static String formatTime(DateTime date) { }
  static String formatRelative(DateTime date) { }
}
```

**extensions.dart**:
```dart
extension StringExtension on String {
  String capitalize() { }
  bool get isValidEmail { }
}

extension DateTimeExtension on DateTime {
  bool isSameDate(DateTime other) { }
  DateTime get startOfDay { }
}
```

---

### 8️⃣ **core/services/** - Platform Services
**Purpose**: Wrappers for external services.

```
core/services/
├── isar_service.dart           # Local database
├── storage_service.dart        # Firebase Storage
├── notification_service.dart   # FCM
└── qr_service.dart             # QR generation/scanning
```

**Why Service Layer**:
- Abstract external dependencies
- Easy to test (mock services)
- Centralized configuration
- Reusable across app

**Example**:
```dart
class NotificationService {
  Future<void> initialize() { }
  Future<void> subscribeToTopic(String topic) { }
  Future<void> sendNotification(String userId, String message) { }
}
```

---

### 9️⃣ **core/di/** - Dependency Injection
**Purpose**: Register all dependencies (repositories, datasources, services).

```
core/di/
├── injection_container.dart    # GetIt setup
└── service_locator.dart        # Registration logic
```

**injection_container.dart**:
```dart
final getIt = GetIt.instance;

Future<void> setupDependencyInjection() async {
  // Services
  getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  
  // Repositories
  getIt.registerLazySingleton<StudentRepository>(
    () => StudentRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
    ),
  );
  
  // Cubits (Factory - new instance each time)
  getIt.registerFactory<StudentListCubit>(
    () => StudentListCubit(repository: getIt()),
  );
}
```

**Why GetIt**:
- No BuildContext needed
- Access anywhere: `getIt<StudentRepository>()`
- Easy to test
- Lazy loading
- Singleton support

---

### 🔟 **config/routes/** - Navigation
**Purpose**: Centralized routing configuration.

```
config/routes/
├── app_router.dart       # GoRouter setup
├── route_names.dart      # Route constants
└── route_guards.dart     # Auth protection
```

**app_router.dart**:
```dart
class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/home',
        name: RouteNames.home,
        builder: (context, state) => const HomeScreen(),
      ),
      // ... more routes
    ],
    redirect: (context, state) {
      // Auth guard logic
    },
  );
}
```

**route_names.dart**:
```dart
class RouteNames {
  static const splash = 'splash';
  static const login = 'login';
  static const home = 'home';
  static const studentsList = 'students_list';
  static const studentDetails = 'student_details';
}
```

**Why Centralized**:
- Type-safe navigation
- Easy to find routes
- Consistent navigation
- Deep linking support

---

## 🎨 Theme Structure

### config/theme/

**app_colors.dart**:
```dart
class AppColors {
  // Primary
  static const primary = Color(0xFF2196F3);
  static const primaryDark = Color(0xFF1976D2);
  
  // Status
  static const success = Color(0xFF4CAF50);
  static const error = Color(0xFFF44336);
  static const warning = Color(0xFFFF9800);
  
  // Text
  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF757575);
}
```

**app_text_styles.dart**:
```dart
class AppTextStyles {
  static const h1 = TextStyle(fontSize: 32, fontWeight: FontWeight.bold);
  static const h2 = TextStyle(fontSize: 28, fontWeight: FontWeight.bold);
  static const bodyLarge = TextStyle(fontSize: 16);
  static const bodyMedium = TextStyle(fontSize: 14);
}
```

**app_dimensions.dart**:
```dart
class AppDimensions {
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
}
```

**app_theme.dart**:
```dart
class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
      ),
      textTheme: TextTheme(
        displayLarge: AppTextStyles.h1,
        displayMedium: AppTextStyles.h2,
      ),
    );
  }
}
```

---

## 🌍 Localization Structure

### config/localization/

**app_localizations.dart**:
```dart
abstract class AppLocalizations {
  String get appName;
  String get login;
  String get logout;
  String get students;
  String get teachers;
  // ... all strings
}

class AppLocalizationsDelegate 
    extends LocalizationsDelegate<AppLocalizations> {
  @override
  bool isSupported(Locale locale) {
    return ['ar', 'en'].contains(locale.languageCode);
  }
  
  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(
      locale.languageCode == 'ar' 
        ? AppLocalizationsAr() 
        : AppLocalizationsEn()
    );
  }
}
```

**ar.dart** (Arabic):
```dart
class AppLocalizationsAr extends AppLocalizations {
  @override
  String get appName => 'دراسة ملوي';
  
  @override
  String get login => 'تسجيل الدخول';
  
  @override
  String get students => 'الطلاب';
}
```

**en.dart** (English):
```dart
class AppLocalizationsEn extends AppLocalizations {
  @override
  String get appName => 'ProfZone';
  
  @override
  String get login => 'Login';
  
  @override
  String get students => 'Students';
}
```

**Usage**:
```dart
// In widgets
final l10n = AppLocalizations.of(context)!;
Text(l10n.students);
```

---

## 📦 Feature Implementation Pattern

### Example: Complete Feature Structure

Let's break down `features/students/` as example:

```
students/
├── data/
│   ├── models/
│   │   ├── student_model.dart           # Student data structure
│   │   └── student_model.g.dart         # Generated code
│   ├── datasources/
│   │   ├── student_remote_datasource.dart   # Firestore operations
│   │   └── student_local_datasource.dart    # Isar operations
│   └── repositories/
│       └── student_repository_impl.dart     # Data orchestration
└── presentation/
    ├── cubit/
    │   ├── student_list_cubit.dart          # List screen logic
    │   ├── student_list_state.dart
    │   ├── student_details_cubit.dart       # Details screen logic
    │   ├── student_details_state.dart
    │   ├── add_student_cubit.dart           # Add screen logic
    │   └── add_student_state.dart
    ├── screens/
    │   ├── students_list_screen.dart        # Main list view
    │   ├── student_details_screen.dart      # Details view
    │   ├── add_student_screen.dart          # Add new student
    │   └── edit_student_screen.dart         # Edit existing
    └── widgets/
        ├── student_card.dart                # List item
        ├── student_list_item.dart           # Alternative list item
        ├── student_info_section.dart        # Info display
        ├── student_stats_widget.dart        # Stats display
        ├── student_search_bar.dart          # Search input
        └── student_filter_sheet.dart        # Filter bottom sheet
```

### File Responsibilities:

**1. student_model.dart**
- Define Student data structure
- Firestore serialization (fromFirestore, toFirestore)
- JSON serialization (fromJson, toJson)
- Equatable for comparison
- Copyables for updates

**2. student_remote_datasource.dart**
- Firestore CRUD operations
- Query students by teacher
- Pagination logic
- Real-time listeners
- Upload images to Storage

**3. student_local_datasource.dart**
- Isar CRUD operations (offline)
- Cache students locally
- Query cached data
- Sync logic

**4. student_repository_impl.dart**
- Check network connectivity
- Try remote, fallback to local
- Error handling
- Return Failure objects
- Coordinate remote + local

**5. student_list_cubit.dart**
- Load students list
- Pagination logic
- Search/filter students
- Refresh data
- Handle loading/error states

**6. students_list_screen.dart**
- Display list of students
- Handle pull-to-refresh
- Navigate to details
- Show FAB for add student
- BlocBuilder for state

**7. student_card.dart**
- Display single student in list
- Show photo, name, phone
- Tap gesture
- Reusable component

---

## 🔄 Data Flow Example

### Adding a Student (Complete Flow)

**1. User Action** (students_list_screen.dart)
```dart
FloatingActionButton(
  onPressed: () => context.go('/students/add'),
  child: Icon(Icons.add),
)
```

**2. Navigate to Add Screen** (add_student_screen.dart)
```dart
class AddStudentScreen extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AddStudentCubit>(),
      child: AddStudentForm(),
    );
  }
}
```

**3. User Fills Form & Submits** (add_student_form.dart)
```dart
ElevatedButton(
  onPressed: () {
    if (_formKey.currentState!.validate()) {
      context.read<AddStudentCubit>().addStudent(
        name: _nameController.text,
        phone: _phoneController.text,
        // ...
      );
    }
  },
  child: Text('Add Student'),
)
```

**4. Cubit Handles Logic** (add_student_cubit.dart)
```dart
class AddStudentCubit extends Cubit<AddStudentState> {
  final StudentRepository repository;
  
  Future<void> addStudent({...}) async {
    emit(AddStudentLoading());
    
    final student = StudentModel(...);
    final result = await repository.addStudent(student);
    
    if (result.failure != null) {
      emit(AddStudentError(result.failure!.message));
    } else {
      emit(AddStudentSuccess());
    }
  }
}
```

**5. Repository Coordinates** (student_repository_impl.dart)
```dart
Future<({Failure? failure})> addStudent(StudentModel student) async {
  if (!await networkInfo.isConnected) {
    return (failure: NetworkFailure('No internet'));
  }
  
  try {
    await remoteDataSource.addStudent(student);
    await localDataSource.cacheStudent(student);
    return (failure: null);
  } on ServerException catch (e) {
    return (failure: ServerFailure(e.message));
  }
}
```

**6. Remote DataSource Executes** (student_remote_datasource.dart)
```dart
Future<void> addStudent(StudentModel student) async {
  try {
    await firestore
        .collection('students')
        .doc(student.id)
        .set(student.toFirestore());
  } catch (e) {
    throw ServerException(e.toString());
  }
}
```

**7. UI Responds** (add_student_screen.dart)
```dart
BlocListener<AddStudentCubit, AddStudentState>(
  listener: (context, state) {
    if (state is AddStudentSuccess) {
      context.pop(); // Go back to list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Student added successfully')),
      );
    } else if (state is AddStudentError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
    }
  },
  child: ...,
)
```

---

## 📏 File Size Guidelines

### Keep Files Small

**Screen Files**: Max 250 lines
```
If screen exceeds 250 lines:
✅ Extract widgets to separate files
✅ Break into smaller widgets
✅ Move logic to cubit
```

**Widget Files**: Max 100 lines
```
If widget exceeds 100 lines:
✅ Break into sub-widgets
✅ Extract build methods
✅ Use composition
```

**Cubit Files**: Max 300 lines
```
If cubit exceeds 300 lines:
✅ Split into multiple cubits
✅ One cubit per screen
✅ Extract helper methods
```

**Example of Extraction**:

**Before** (students_list_screen.dart - 350 lines):
```dart
class StudentsListScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(...), // 50 lines
      body: Column(
        children: [
          SearchBar(...),      // 80 lines
          FilterChips(...),    // 60 lines
          StudentsList(...),   // 120 lines
        ],
      ),
    );
  }
}
```

**After** (students_list_screen.dart - 80 lines):
```dart
class StudentsListScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const StudentsAppBar(),
      body: Column(
        children: const [
          StudentSearchBar(),
          StudentFilterChips(),
          StudentsList(),
        ],
      ),
    );
  }
}

// Extracted to:
// widgets/students_app_bar.dart (50 lines)
// widgets/student_search_bar.dart (80 lines)
// widgets/student_filter_chips.dart (60 lines)
// widgets/students_list.dart (120 lines)
```

---

## 🧩 Widget Extraction Rules

### When to Extract

**Extract if**:
- ✅ Widget used 2+ times
- ✅ Widget > 50 lines
- ✅ Clear single responsibility
- ✅ Makes parent cleaner
- ✅ Can be unit tested

**Don't Extract if**:
- ❌ Widget used once, < 30 lines
- ❌ Tightly coupled to parent
- ❌ Requires many parameters
- ❌ Doesn't improve readability

### Example Decision Tree

```
Is widget > 50 lines?
  ├─ YES → Extract
  └─ NO → Is it used 2+ times?
      ├─ YES → Extract
      └─ NO → Keep inline
```

---

## 🔐 Security & Validation

### Where to Validate

**1. UI Level** (Immediate feedback)
```dart
// In form field
TextFormField(
  validator: Validators.email,
  decoration: InputDecoration(
    errorText: errorText,
  ),
)
```

**2. Cubit Level** (Business validation)
```dart
Future<void> addStudent(String name, String phone) async {
  if (name.trim().isEmpty) {
    emit(AddStudentError('Name is required'));
    return;
  }
  
  if (!phone.isValidPhone) {
    emit(AddStudentError('Invalid phone number'));
    return;
  }
  
  // Proceed with addition
}
```

**3. Repository Level** (Data integrity)
```dart
Future<({Failure? failure})> addStudent(StudentModel student) async {
  // Validate model completeness
  if (student.name.isEmpty) {
    return (failure: ValidationFailure('Name required'));
  }
  
  // Proceed with operation
}
```

---

## 🧪 Testing Structure

### Test Files Location

```
test/
├── unit/
│   ├── core/
│   │   └── utils/
│   │       └── validators_test.dart
│   └── features/
│       └── students/
│           ├── data/
│           │   ├── models/
│           │   │   └── student_model_test.dart
│           │   └── repositories/
│           │       └── student_repository_test.dart
│           └── presentation/
│               └── cubit/
│                   └── student_list_cubit_test.dart
├── widget/
│   └── features/
│       └── students/
│           └── screens/
│               └── students_list_screen_test.dart
└── integration/
    └── students_flow_test.dart
```

**Mirror lib/ structure in test/**
- Same folder hierarchy
- Add `_test.dart` suffix
- One test file per source file

---

## 📊 State Management Pattern

### Cubit Pattern (Simplified)

**Why Cubit over Bloc?**
- ✅ Simpler (no events)
- ✅ Less boilerplate
- ✅ Direct method calls
- ✅ Easier to understand
- ✅ Perfect for our use case

### State Structure

**Every Cubit State File**:
```dart
// student_list_state.dart
abstract class StudentListState extends Equatable {
  const StudentListState();
  
  @override
  List<Object?> get props => [];
}

class StudentListInitial extends StudentListState {}

class StudentListLoading extends StudentListState {}

class StudentListLoaded extends StudentListState {
  final List<StudentModel> students;
  final bool hasMore;
  
  const StudentListLoaded({
    required this.students,
    this.hasMore = false,
  });
  
  @override
  List<Object?> get props => [students, hasMore];
}

class StudentListError extends StudentListState {
  final String message;
  
  const StudentListError(this.message);
  
  @override
  List<Object?> get props => [message];
}
```

**Standard States**:
1. `Initial` - Starting state
2. `Loading` - Fetching data
3. `Loaded/Success` - Data ready
4. `Error` - Operation failed

**Optional States**:
- `LoadingMore` - Pagination loading
- `Refreshing` - Pull to refresh
- `Empty` - No data available

---

## 🎯 Dependency Injection Pattern

### GetIt Setup (core/di/injection_container.dart)

```dart
final getIt = GetIt.instance;

Future<void> setupDependencyInjection() async {
  // ===== External =====
  final sharedPrefs = await SharedPreferences.getInstance();
  getIt.registerLazySingleton(() => sharedPrefs);
  
  final isar = await IsarService.initialize();
  getIt.registerLazySingleton(() => isar);
  
  getIt.registerLazySingleton(() => FirebaseAuth.instance);
  getIt.registerLazySingleton(() => FirebaseFirestore.instance);
  getIt.registerLazySingleton(() => FirebaseStorage.instance);
  
  // ===== Core =====
  getIt.registerLazySingleton(() => InternetConnection());
  getIt.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(getIt()),
  );
  
  // ===== Services =====
  getIt.registerLazySingleton<NotificationService>(
    () => NotificationServiceImpl(firebaseMessaging: FirebaseMessaging.instance),
  );
  
  getIt.registerLazySingleton<StorageService>(
    () => StorageServiceImpl(storage: getIt()),
  );
  
  getIt.registerLazySingleton<QRService>(
    () => QRServiceImpl(),
  );
  
  // ===== Auth Feature =====
  _setupAuthFeature();
  
  // ===== Students Feature =====
  _setupStudentsFeature();
  
  // ===== Attendance Feature =====
  _setupAttendanceFeature();
  
  // ... more features
}

void _setupStudentsFeature() {
  // Data Sources
  getIt.registerLazySingleton<StudentRemoteDataSource>(
    () => StudentRemoteDataSourceImpl(
      firestore: getIt(),
      storage: getIt(),
    ),
  );
  
  getIt.registerLazySingleton<StudentLocalDataSource>(
    () => StudentLocalDataSourceImpl(isar: getIt()),
  );
  
  // Repository
  getIt.registerLazySingleton<StudentRepository>(
    () => StudentRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );
  
  // Cubits (Factory - new instance each time)
  getIt.registerFactory(
    () => StudentListCubit(repository: getIt()),
  );
  
  getIt.registerFactory(
    () => StudentDetailsCubit(repository: getIt()),
  );
  
  getIt.registerFactory(
    () => AddStudentCubit(repository: getIt()),
  );
}
```

### Registration Types

**LazySingleton** (Created once when first accessed):
- ✅ Services
- ✅ Repositories
- ✅ Data Sources
- ✅ External dependencies

**Factory** (New instance every time):
- ✅ Cubits
- ✅ Controllers
- ✅ Short-lived objects

**Singleton** (Created immediately):
- ❌ Rarely used
- Only if needed at startup

---

## 🗂️ Constants Organization

### core/constants/

**firestore_constants.dart**:
```dart
class FirestoreConstants {
  // Collections
  static const usersCollection = 'users';
  static const studentsCollection = 'students';
  static const teachersCollection = 'teachers';
  static const groupsCollection = 'groups';
  static const attendanceSessionsCollection = 'attendance_sessions';
  static const attendanceRecordsCollection = 'attendance_records';
  static const homeworksCollection = 'homeworks';
  static const paymentsCollection = 'payments';
  
  // Fields
  static const fieldId = 'id';
  static const fieldName = 'name';
  static const fieldEmail = 'email';
  static const fieldCreatedAt = 'createdAt';
  static const fieldUpdatedAt = 'updatedAt';
}
```

**storage_constants.dart**:
```dart
class StorageConstants {
  static const profileImagesPath = 'profile_images';
  static const studentPhotosPath = 'students/photos';
  static const homeworkAttachmentsPath = 'homework/attachments';
  static const receiptImagesPath = 'payments/receipts';
}
```

**app_constants.dart**:
```dart
class AppConstants {
  // App Info
  static const appName = 'ProfZone';
  static const appVersion = '1.0.0';
  
  // Pagination
  static const pageSize = 20;
  static const maxPageSize = 50;
  
  // Cache
  static const cacheDuration = Duration(hours: 1);
  static const maxCacheAge = Duration(days: 7);
  
  // Image
  static const maxImageSizeMB = 5;
  static const imageQuality = 85;
  static const thumbnailSize = 200;
  
  // Timeouts
  static const connectionTimeout = Duration(seconds: 30);
  static const receiveTimeout = Duration(seconds: 30);
  
  // QR
  static const qrSize = 300;
  static const qrVersion = 1;
  static const qrErrorCorrection = QrErrorCorrectLevel.M;
}
```

---

## 🎨 Widget Library Structure

### Creating Consistent Widgets

**Button Hierarchy**:
```
core/widgets/buttons/
├── base_button.dart          # Base button (private)
├── primary_button.dart       # Main action (public)
├── secondary_button.dart     # Secondary action (public)
├── text_button_widget.dart   # Text only (public)
└── icon_button_widget.dart   # Icon only (public)
```

**base_button.dart** (Internal use only):
```dart
class _BaseButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  
  const _BaseButton({
    required this.child,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.borderRadius,
  });
  
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: padding ?? const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius ?? BorderRadius.circular(12),
        ),
      ),
      child: child,
    );
  }
}
```

**primary_button.dart** (Public API):
```dart
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });
  
  @override
  Widget build(BuildContext context) {
    return _BaseButton(
      onPressed: isLoading ? null : onPressed,
      backgroundColor: AppColors.primary,
      child: isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
          : icon != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                    Text(label),
                  ],
                )
              : Text(label),
    );
  }
}
```

**Usage**:
```dart
PrimaryButton(
  label: 'Add Student',
  icon: Icons.add,
  onPressed: () => context.read<StudentListCubit>().addStudent(),
  isLoading: state is StudentListLoading,
)
```

---

## 🔄 Offline-First Pattern (Attendance)

### Special Case: Attendance Feature

**Why Offline-First**:
- Teachers mark attendance in poor network areas
- Can't lose attendance data
- Must work without internet
- Sync when online

### Implementation

**attendance/data/models/**:
```
├── attendance_session_model.dart       # Firestore model
├── attendance_record_model.dart        # Firestore model
└── attendance_session_local_model.dart # Isar model
```

**Isar Model** (Local storage):
```dart
@collection
class AttendanceSessionLocal {
  Id id = Isar.autoIncrement;
  
  late String sessionId;
  late String teacherId;
  late String groupId;
  late DateTime date;
  
  late bool synced;
  late String syncStatus; // pending | syncing | synced | failed
  
  DateTime? createdAt;
  DateTime? lastSyncAttempt;
  int? syncRetries;
  String? syncError;
}
```

**attendance_local_datasource.dart**:
```dart
class AttendanceLocalDataSourceImpl 
    implements AttendanceLocalDataSource {
  final Isar isar;
  
  Future<void> saveSessionLocally(AttendanceSessionModel session) async {
    final localSession = AttendanceSessionLocal()
      ..sessionId = session.id
      ..teacherId = session.teacherId
      ..synced = false
      ..syncStatus = 'pending';
    
    await isar.writeTxn(() async {
      await isar.attendanceSessionLocals.put(localSession);
    });
  }
  
  Future<List<AttendanceSessionLocal>> getUnsyncedSessions() async {
    return await isar.attendanceSessionLocals
        .filter()
        .syncedEqualTo(false)
        .findAll();
  }
}
```

**attendance_repository_impl.dart** (Sync logic):
```dart
Future<({Failure? failure})> markAttendance(
  String sessionId,
  String studentId,
  String status,
) async {
  // 1. Save locally first (ALWAYS works)
  try {
    await localDataSource.saveAttendanceRecord(
      sessionId: sessionId,
      studentId: studentId,
      status: status,
    );
  } catch (e) {
    return (failure: CacheFailure('Failed to save locally'));
  }
  
  // 2. Try to sync to remote (if online)
  if (await networkInfo.isConnected) {
    try {
      await remoteDataSource.markAttendance(
        sessionId: sessionId,
        studentId: studentId,
        status: status,
      );
      
      // Mark as synced
      await localDataSource.markAsSynced(sessionId, studentId);
    } catch (e) {
      // Sync failed, will retry later
      // But local save succeeded, so return success
    }
  }
  
  return (failure: null);
}

// Background sync job (called periodically)
Future<void> syncPendingAttendance() async {
  if (!await networkInfo.isConnected) return;
  
  final unsynced = await localDataSource.getUnsyncedRecords();
  
  for (final record in unsynced) {
    try {
      await remoteDataSource.markAttendance(/*...*/);
      await localDataSource.markAsSynced(record.sessionId, record.studentId);
    } catch (e) {
      // Log error, will retry next time
    }
  }
}
```

---

## 📱 Screen Categories

### Screen Types & Naming

**1. List Screens** - Display collection
```
{entity}_list_screen.dart
- students_list_screen.dart
- groups_list_screen.dart
- payments_list_screen.dart
```

**2. Details Screens** - Show single item
```
{entity}_details_screen.dart
- student_details_screen.dart
- group_details_screen.dart
- payment_details_screen.dart
```

**3. Form Screens** - Create/Edit
```
{action}_{entity}_screen.dart
- add_student_screen.dart
- edit_student_screen.dart
- create_group_screen.dart
```

**4. Dashboard Screens** - Overview/Stats
```
{role}_dashboard_screen.dart
- teacher_dashboard_screen.dart
- student_dashboard_screen.dart
- analytics_dashboard_screen.dart
```

**5. Process Screens** - Multi-step
```
{process}_{step}_screen.dart
- mark_attendance_screen.dart
- grade_homework_screen.dart
- payment_method_screen.dart
```

---

## 🎭 Widget Composition Pattern

### Build Complex UIs from Small Parts

**Example: Student Details Screen**

**Bad** (400 lines in one file):
```dart
class StudentDetailsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(...),  // 50 lines
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile header - 80 lines
            Container(...)
            
            // Stats section - 100 lines
            Row(...)
            
            // Attendance section - 80 lines
            Card(...)
            
            // Homework section - 90 lines
            Card(...)
          ],
        ),
      ),
    );
  }
}
```

**Good** (50 lines in screen, rest extracted):
```dart
class StudentDetailsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const StudentDetailsAppBar(),
      body: const SingleChildScrollView(
        child: Column(
          children: [
            StudentProfileHeader(),
            StudentStatsSection(),
            StudentAttendanceSection(),
            StudentHomeworkSection(),
          ],
        ),
      ),
    );
  }
}

// Each widget in separate file:
// widgets/student_profile_header.dart (80 lines)
// widgets/student_stats_section.dart (100 lines)
// widgets/student_attendance_section.dart (80 lines)
// widgets/student_homework_section.dart (90 lines)
```

**Benefits**:
- ✅ Easy to find code
- ✅ Easy to test individual parts
- ✅ Reusable components
- ✅ Clear responsibilities
- ✅ Parallel development possible

---

## 🧱 Repository Pattern Deep Dive

### Why Repository?

**Without Repository** (Direct Firestore in Cubit):
```dart
// ❌ BAD: Cubit talking directly to Firestore
class StudentListCubit extends Cubit<StudentListState> {
  final FirebaseFirestore firestore;
  
  Future<void> loadStudents() async {
    emit(StudentListLoading());
    
    try {
      final snapshot = await firestore
          .collection('students')
          .where('teacherId', '==', teacherId)
          .get();
      
      final students = snapshot.docs
          .map((doc) => StudentModel.fromFirestore(doc))
          .toList();
      
      emit(StudentListLoaded(students));
    } catch (e) {
      emit(StudentListError(e.toString()));
    }
  }
}

// Problems:
// 1. Cubit knows about Firestore (tight coupling)
// 2. Can't test without Firebase
// 3. Can't switch to different backend
// 4. No offline support
// 5. Error handling mixed with logic
```

**With Repository** (Clean separation):
```dart
// ✅ GOOD: Cubit talks to abstraction
class StudentListCubit extends Cubit<StudentListState> {
  final StudentRepository repository;
  
  Future<void> loadStudents() async {
    emit(StudentListLoading());
    
    final result = await repository.getStudents();
    
    if (result.failure != null) {
      emit(StudentListError(result.failure!.message));
    } else {
      emit(StudentListLoaded(result.students!));
    }
  }
}

// Benefits:
// 1. Cubit doesn't know about Firestore
// 2. Easy to test (mock repository)
// 3. Can switch backend easily
// 4. Repository handles offline logic
// 5. Clean error handling
```

---

## 📚 Complete Feature Checklist

### When Creating New Feature

**For each new feature, create:**

✅ **Data Layer**:
- [ ] `models/{entity}_model.dart` - Data structure
- [ ] `datasources/{entity}_remote_datasource.dart` - Firestore operations
- [ ] `datasources/{entity}_local_datasource.dart` - If offline support needed
- [ ] `repositories/{entity}_repository_impl.dart` - Data orchestration

✅ **Presentation Layer**:
- [ ] `cubit/{feature}_cubit.dart` - State management logic
- [ ] `cubit/{feature}_state.dart` - All possible states
- [ ] `screens/{feature}_screen.dart` - Main screen(s)
- [ ] `widgets/{specific}_widget.dart` - Feature-specific widgets

✅ **Dependency Injection**:
- [ ] Register data sources in `core/di/injection_container.dart`
- [ ] Register repository
- [ ] Register cubit as factory

✅ **Routes**:
- [ ] Add route to `config/routes/app_router.dart`
- [ ] Add route name to `config/routes/route_names.dart`

✅ **Tests** (if time permits):
- [ ] Unit test for cubit
- [ ] Unit test for repository
- [ ] Widget test for main screen

---

## 🎯 Best Practices Summary

### DO ✅

1. **Keep files small** - Max 250 lines per file
2. **Extract widgets** - If used 2+ times or > 50 lines
3. **Use const** - Everywhere possible for performance
4. **Name properly** - Follow conventions strictly
5. **One responsibility** - Each file does ONE thing
6. **Inject dependencies** - Use GetIt, not direct instantiation
7. **Handle errors** - Always catch and show user-friendly messages
8. **Use Equatable** - For all models and states
9. **Document complex code** - Add comments for tricky logic
10. **Follow folder structure** - Don't deviate from pattern

### DON'T ❌

1. **Don't mix concerns** - Keep layers separate
2. **Don't skip error handling** - Always handle failures
3. **Don't hardcode strings** - Use constants or localization
4. **Don't use print()** - Use AppLogger
5. **Don't ignore lint warnings** - Fix them immediately
6. **Don't create god classes** - Break into smaller pieces
7. **Don't duplicate code** - Extract to core if used multiple times
8. **Don't forget async/await** - Handle async properly
9. **Don't commit commented code** - Delete it
10. **Don't skip testing** - At least test critical flows

---

## 🔍 Finding Code Quickly

### Where is...?

**"Where's the student list screen?"**
```
lib/features/students/presentation/screens/students_list_screen.dart
```

**"Where's the student model?"**
```
lib/features/students/data/models/student_model.dart
```

**"Where's the student repository?"**
```
lib/features/students/data/repositories/student_repository_impl.dart
```

**"Where's the primary button?"**
```
lib/core/widgets/buttons/primary_button.dart
```

**"Where's the email validator?"**
```
lib/core/utils/validators.dart
```

**"Where's the app theme?"**
```
lib/config/theme/app_theme.dart
```

**"Where's the dependency injection setup?"**
```
lib/core/di/injection_container.dart
```

**"Where's the router configuration?"**
```
lib/config/routes/app_router.dart
```

### Pattern Recognition

```
Feature code:          lib/features/{feature}/
Core shared code:      lib/core/
Configuration:         lib/config/
Main entry:            lib/main.dart

Within feature:
  Data stuff:          data/
  UI stuff:            presentation/
  
Within presentation:
  Logic:               cubit/
  Screens:             screens/
  Widgets:             widgets/
```

---

## 📈 Scalability Considerations

### Why This Structure Scales

**1. Feature Independence**
- Each feature is self-contained
- Can develop features in parallel
- Easy to add/remove features
- Clear feature boundaries

**2. Code Reusability**
- Core widgets used everywhere
- Shared utilities
- Common patterns
- DRY principle

**3. Team Collaboration**
- Clear ownership (one dev per feature)
- No merge conflicts (different folders)
- Easy code review
- Parallel development

**4. Maintainability**
- Easy to find code
- Predictable structure
- Small files (easy to understand)
- Clear dependencies

**5. Testing**
- Each layer testable independently
- Mock repositories for cubit tests
- Widget tests for UI
- Integration tests for flows

---

## 🚀 Implementation Order

### Recommended Development Sequence

**Phase 1: Core Setup**
```
1. main.dart
2. config/firebase_options.dart
3. config/theme/ (all theme files)
4. config/routes/app_router.dart
5. core/di/injection_container.dart
6. core/errors/ (exceptions, failures)
7. core/network/network_info.dart
8. core/services/ (all services)
9. core/utils/ (all utilities)
10. core/widgets/ (common widgets)
```

**Phase 2: Authentication**
```
1. features/auth/data/models/user_model.dart
2. features/auth/data/datasources/auth_remote_datasource.dart
3. features/auth/data/repositories/auth_repository_impl.dart
4. features/auth/presentation/cubit/auth_cubit.dart
5. features/auth/presentation/cubit/auth_state.dart
6. features/auth/presentation/screens/splash_screen.dart
7. features/auth/presentation/screens/login_screen.dart
8. features/auth/presentation/widgets/login_form.dart
9. Register in DI
10. Add routes
```

**Phase 3: Home/Dashboard**
```
1. features/home/data/ (models, datasources, repository)
2. features/home/presentation/cubit/
3. features/home/presentation/screens/home_screen.dart
4. features/home/presentation/widgets/
5. Register in DI
6. Add routes
```

**Phase 4: Students Management**
```
1. features/students/data/
2. features/students/presentation/cubit/
3. features/students/presentation/screens/
4. features/students/presentation/widgets/
5. Register in DI
6. Add routes
```

**Phase 5: Groups**
**Phase 6: Attendance (with offline support)**
**Phase 7: Homework**
**Phase 8: Payments**
**Phase 9: Other Features**

---

## 📝 File Templates

### Quick Start Templates

**New Model Template**:
```dart
// lib/features/{feature}/data/models/{entity}_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class EntityModel extends Equatable {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  const EntityModel({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });
  
  factory EntityModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EntityModel(
      id: doc.id,
      name: data['name'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
  
  @override
  List<Object?> get props => [id, name, createdAt, updatedAt];
}
```

**New Cubit Template**:
```dart
// lib/features/{feature}/presentation/cubit/{feature}_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '{feature}_state.dart';
import '../../data/repositories/{entity}_repository_impl.dart';

class FeatureCubit extends Cubit<FeatureState> {
  final EntityRepository repository;
  
  FeatureCubit({required this.repository}) : super(FeatureInitial());
  
  Future<void> loadData() async {
    emit(FeatureLoading());
    
    final result = await repository.getData();
    
    if (result.failure != null) {
      emit(FeatureError(result.failure!.message));
    } else if (result.data != null) {
      emit(FeatureLoaded(result.data!));
    }
  }
}
```

**New Screen Template**:
```dart
// lib/features/{feature}/presentation/screens/{feature}_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/{feature}_cubit.dart';
import '../cubit/{feature}_state.dart';

class FeatureScreen extends StatelessWidget {
  const FeatureScreen({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature Title'),
      ),
      body: BlocBuilder<FeatureCubit, FeatureState>(
        builder: (context, state) {
          if (state is FeatureLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (state is FeatureError) {
            return Center(child: Text(state.message));
          }
          
          if (state is FeatureLoaded) {
            return ListView.builder(
              itemCount: state.items.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(state.items[index].name),
                );
              },
            );
          }
          
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
```

---

## 🎓 Learning Path

### For New Developers

**Week 1: Understand Structure**
- Read this document completely
- Explore existing code
- Understand folder organization
- Learn naming conventions

**Week 2: Core Concepts**
- Clean Architecture principles
- Repository pattern
- Cubit state management
- Dependency injection with GetIt

**Week 3: Build First Feature**
- Pick a simple feature
- Follow the pattern exactly
- Ask for code review
- Learn from feedback

**Week 4: Advanced Topics**
- Offline-first patterns
- Error handling strategies
- Performance optimization
- Testing approaches

---

## 📋 Code Review Checklist

### Before Submitting PR

**Structure**:
- [ ] Files in correct folders
- [ ] Naming conventions followed
- [ ] No files > 250 lines
- [ ] Widgets extracted properly

**Code Quality**:
- [ ] No lint warnings
- [ ] Used const where possible
- [ ] Proper error handling
- [ ] No hardcoded strings

**Architecture**:
- [ ] Layers separated correctly
- [ ] Repository pattern used
- [ ] Cubit for state management
- [ ] Dependency injection used

**Documentation**:
- [ ] Complex code commented
- [ ] Public APIs documented
- [ ] README updated if needed

**Testing**:
- [ ] Critical paths tested
- [ ] Cubit tests written
- [ ] Widget tests for main screens

---

## 🎯 Final Notes

### Key Takeaways

1. **Consistency is King** - Follow patterns religiously
2. **Small is Beautiful** - Keep files small and focused
3. **Separation of Concerns** - Each layer has clear responsibility
4. **Feature-First** - Code organized by feature, not by type
5. **Testability** - Structure enables easy testing
6. **Scalability** - Supports 1M+ users and large teams
7. **Maintainability** - Easy to find, understand, and modify code

### Success Metrics

✅ **You're doing it right if**:
- Can find any code in < 10 seconds
- New features take predictable time
- Tests are easy to write
- No merge conflicts
- Code reviews are fast
- New developers onboard quickly

❌ **Warning signs**:
- Can't find where to put new code
- Files keep growing > 300 lines
- Duplicate code everywhere
- Tests are hard to write
- Constant merge conflicts
- Takes hours to understand code

---

**Document Version**: 1.0  
**Last Updated**: Initial Structure Design  
**Status**: Ready for Implementation  

**Total Folders**: ~120  
**Total Files**: ~200+  
**Features**: 12+  

---

*End of Flutter Folder Structure Documentation*
