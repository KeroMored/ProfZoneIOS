# Design Document

## Overview

هذا المستند يحدد التصميم الفني لنظام إشعارات Firebase Cloud Messaging (FCM) في تطبيق ProfZone. النظام يتيح للمدرسين إرسال إشعارات مستهدفة للطلاب باستخدام نمط Topic-based subscription، مع دعم كامل للإشعارات في الخلفية والمقدمة، وواجهة مستخدم عربية متكاملة لإدارة الإشعارات وعرض السجل التاريخي.

### Key Features

- **Device Token Management**: إدارة تلقائية لرموز الأجهزة عند تسجيل الدخول والخروج
- **Topic-Based Subscriptions**: اشتراك ذكي في القنوات بناءً على دور المستخدم (طالب/مدرس)
- **Teacher Notification Interface**: واجهة بسيطة للمدرسين لإرسال إشعارات جماعية أو مستهدفة
- **Rich Notifications**: إشعارات قابلة للتوسيع بتنسيق BigTextStyle
- **Notification History**: سجل كامل للإشعارات المرسلة مع الإحصائيات
- **Secure Cloud Function**: إرسال آمن عبر Firebase Cloud Functions بدون تعريض مفاتيح الخادم

### Design Goals

1. **الأمان**: استخدام Cloud Functions لحماية FCM server key
2. **البساطة**: واجهة مستخدم سهلة وواضحة باللغة العربية
3. **الموثوقية**: معالجة الأخطاء وإعادة المحاولة التلقائية
4. **الأداء**: اشتراكات Topic-based لتقليل التكلفة والتعقيد
5. **القابلية للصيانة**: بنية Clean Architecture مع فصل واضح للمسؤوليات

## Architecture

### High-Level Architecture

يتبع النظام معمارية Clean Architecture مع ثلاث طبقات رئيسية:

```
┌─────────────────────────────────────────────────────────────┐
│                     Presentation Layer                       │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │   Screens    │  │    Cubits    │  │    States    │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      Domain Layer                            │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Repositories │  │   Use Cases  │  │   Entities   │      │
│  │ (Interfaces) │  │   (Future)   │  │    (Models)  │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                       Data Layer                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Repositories │  │ Data Sources │  │    Models    │      │
│  │    (Impl)    │  │   (Remote)   │  │              │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

### System Components Diagram

```mermaid
graph TB
    subgraph "Flutter App"
        A[SendNotificationScreen] --> B[NotificationCubit]
        C[NotificationHistoryScreen] --> D[NotificationHistoryCubit]
        E[SettingsScreen] --> A
        F[FCMService] --> G[FirebaseMessaging]
        H[NotificationHandler] --> G
        B --> I[NotificationRepository]
        D --> I
        I --> J[NotificationRemoteDataSource]
        J --> K[Cloud Functions]
        J --> L[Firestore]
        F --> G
    end
    
    subgraph "Firebase Backend"
        K --> M[FCM Admin SDK]
        M --> N[FCM Topics]
        L --> O[notification_logs]
        P[Auth] --> K
    end
    
    subgraph "Device"
        N --> Q[System Notifications]
        H --> Q
        H --> R[In-App SnackBar]
    end
```

### Authentication & Authorization Flow

```mermaid
sequenceDiagram
    participant U as User
    participant A as AuthService
    participant F as FCMService
    participant FB as Firebase
    participant FS as Firestore
    
    U->>A: Login (Google/StudentCode)
    A->>FB: Authenticate
    FB-->>A: Auth Success
    A->>F: onAuthStateChanged(user)
    F->>FB: getToken()
    FB-->>F: deviceToken
    F->>FS: Update user.fcmToken
    
    alt User is Student
        F->>FB: subscribeToTopic("all_students")
        F->>FB: subscribeToTopic("teacher_${teacherId}")
    else User is Teacher
        Note over F: No topic subscriptions
    end
    
    F-->>A: Token saved & subscribed
    A-->>U: Login Complete
```


### Notification Sending Flow

```mermaid
sequenceDiagram
    participant T as Teacher
    participant UI as SendNotificationScreen
    participant C as NotificationCubit
    participant R as NotificationRepository
    participant CF as Cloud Function
    participant FCM as FCM Admin SDK
    participant FS as Firestore
    
    T->>UI: Enter message & select audience
    T->>UI: Click "إرسال"
    UI->>C: sendNotification()
    C->>R: sendNotification(params)
    R->>CF: POST /sendNotification
    
    CF->>CF: Verify teacher role
    CF->>CF: Determine topic
    CF->>FCM: sendToTopic(topic, payload)
    FCM-->>CF: Success (recipientCount)
    CF->>FS: Save to notification_logs
    CF-->>R: {success, recipientCount}
    R-->>C: Either<Failure, int>
    C-->>UI: NotificationSent state
    UI-->>T: "تم إرسال الإشعار لـ X طالب"
```

## Components and Interfaces

### Feature Directory Structure

```
lib/features/notifications/
├── data/
│   ├── datasources/
│   │   └── notification_remote_datasource.dart
│   ├── models/
│   │   ├── notification_payload_model.dart
│   │   └── notification_log_model.dart
│   └── repositories/
│       └── notification_repository_impl.dart
├── domain/
│   └── repositories/
│       └── notification_repository.dart
└── presentation/
    ├── cubit/
    │   ├── notification_cubit.dart
    │   ├── notification_state.dart
    │   ├── notification_history_cubit.dart
    │   └── notification_history_state.dart
    ├── screens/
    │   ├── send_notification_screen.dart
    │   └── notification_history_screen.dart
    └── widgets/
        ├── audience_selector.dart
        ├── notification_message_field.dart
        └── notification_history_card.dart
```


### Core Service: FCMService

```
lib/core/services/
└── fcm_service.dart
```

المسؤوليات:
- Initialize Firebase Messaging
- Request notification permissions
- Manage device token lifecycle (get, save, update, delete)
- Handle topic subscriptions/unsubscriptions
- Integrate with auth state changes

### Core Handler: NotificationHandler

```
lib/core/handlers/
└── notification_handler.dart
```

المسؤوليات:
- Handle foreground messages (show system notification + snackbar)
- Handle background messages (show system notification)
- Handle notification tap events (open app)
- Format notifications with BigTextStyle

### Presentation Layer Components

#### 1. SendNotificationScreen

**المسؤوليات:**
- عرض واجهة إرسال الإشعارات للمدرسين فقط
- اختيار الجمهور المستهدف (لكل الطلبة / لطلابي فقط)
- إدخال محتوى الإشعار مع تحقق من الصحة
- عرض عداد الأحرف والتحذيرات
- معالجة حالات الإرسال (loading, success, error)

**State Management:**
- NotificationCubit

**UI Elements:**
- Radio buttons لاختيار الجمهور
- TextField متعدد الأسطر مع حد أقصى 500 حرف
- Character counter
- زر "إرسال" (enabled/disabled حسب validation)
- زر "السجل" في AppBar

#### 2. NotificationHistoryScreen

**المسؤوليات:**
- عرض قائمة الإشعارات المرسلة من المدرس
- ترتيب الإشعارات من الأحدث للأقدم
- عرض dialog بالنص الكامل عند النقر
- معالجة حالة القائمة الفارغة

**State Management:**
- NotificationHistoryCubit

**UI Elements:**
- ListView of NotificationHistoryCard
- Empty state message
- Pull-to-refresh

#### 3. Settings Screen Integration

**التعديل المطلوب:**
- إضافة زر "إرسال إشعار" بعد زر "إعدادات الإشعارات"
- إظهار الزر للمدرسين فقط
- الانتقال إلى SendNotificationScreen عند النقر


### Business Logic Layer (Cubits)

#### NotificationCubit

**States:**
```dart
abstract class NotificationState extends Equatable {
  const NotificationState();
}

class NotificationInitial extends NotificationState {}

class NotificationSending extends NotificationState {}

class NotificationSent extends NotificationState {
  final int recipientCount;
  const NotificationSent(this.recipientCount);
}

class NotificationError extends NotificationState {
  final String message;
  const NotificationError(this.message);
}
```

**Methods:**
- `sendNotification({required String teacherId, required String teacherName, required String message, required String targetAudience})`
- `reset()` - للرجوع إلى Initial state

#### NotificationHistoryCubit

**States:**
```dart
abstract class NotificationHistoryState extends Equatable {
  const NotificationHistoryState();
}

class NotificationHistoryInitial extends NotificationHistoryState {}

class NotificationHistoryLoading extends NotificationHistoryState {}

class NotificationHistoryLoaded extends NotificationHistoryState {
  final List<NotificationLogModel> logs;
  const NotificationHistoryLoaded(this.logs);
}

class NotificationHistoryError extends NotificationHistoryState {
  final String message;
  const NotificationHistoryError(this.message);
}
```

**Methods:**
- `loadHistory(String teacherId)`
- `refresh(String teacherId)`


### Repository Layer

#### NotificationRepository (Interface)

```dart
abstract class NotificationRepository {
  /// إرسال إشعار عبر Cloud Function
  Future<Either<Failure, int>> sendNotification({
    required String teacherId,
    required String teacherName,
    required String message,
    required String targetAudience, // "all" or "my_students"
  });
  
  /// جلب سجل الإشعارات المرسلة من المدرس
  Future<Either<Failure, List<NotificationLogModel>>> getNotificationHistory({
    required String teacherId,
    int limit = 50,
  });
  
  /// الاشتراك في Topic
  Future<Either<Failure, void>> subscribeToTopic(String topic);
  
  /// إلغاء الاشتراك من Topic
  Future<Either<Failure, void>> unsubscribeFromTopic(String topic);
}
```

#### NotificationRepositoryImpl

**المسؤوليات:**
- تنفيذ واجهة NotificationRepository
- استدعاء NotificationRemoteDataSource
- تحويل الاستثناءات إلى Failure objects
- التحقق من الاتصال بالشبكة (إذا لزم الأمر)

**Dependencies:**
- NotificationRemoteDataSource
- NetworkInfo (optional)

### Data Source Layer

#### NotificationRemoteDataSource

**المسؤوليات:**
- استدعاء Cloud Function `sendNotification`
- القراءة من Firestore collection `notification_logs`
- التفاعل مع Firebase Messaging للاشتراكات

**Methods:**
```dart
abstract class NotificationRemoteDataSource {
  /// استدعاء Cloud Function لإرسال الإشعار
  Future<int> sendNotification({
    required String teacherId,
    required String teacherName,
    required String message,
    required String targetAudience,
  });
  
  /// جلب سجل الإشعارات من Firestore
  Future<List<NotificationLogModel>> getNotificationHistory({
    required String teacherId,
    int limit = 50,
  });
  
  /// الاشتراك في topic
  Future<void> subscribeToTopic(String topic);
  
  /// إلغاء الاشتراك من topic
  Future<void> unsubscribeFromTopic(String topic);
}
```


## Data Models

### 1. UserModel Extension

**التعديل المطلوب على UserModel:**

إضافة حقل `fcmToken` إلى النموذج الحالي:

```dart
class UserModel extends Equatable {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String? studentCode;
  final String? deviceId;
  final String? fcmToken; // ✅ NEW FIELD
  final bool rememberDevice;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  
  // ... constructor, fromFirestore, toFirestore, copyWith
}
```

**Firestore Document Structure (users collection):**
```json
{
  "id": "user123",
  "email": "teacher@example.com",
  "name": "أحمد محمود",
  "role": "teacher",
  "fcmToken": "fK7j...token...xyz", // ✅ NEW
  "phoneNumber": "+20123456789",
  "lastLoginAt": Timestamp,
  "createdAt": Timestamp,
  "updatedAt": Timestamp,
  "isActive": true
}
```

### 2. NotificationPayloadModel

نموذج بيانات الإشعار المرسل عبر FCM:

```dart
class NotificationPayloadModel extends Equatable {
  final String title;          // "ProfZone"
  final String body;            // Message content
  final String teacherName;     // اسم المدرس المرسل
  final String teacherId;       // معرف المدرس
  final DateTime sentAt;        // وقت الإرسال
  
  const NotificationPayloadModel({
    required this.title,
    required this.body,
    required this.teacherName,
    required this.teacherId,
    required this.sentAt,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'teacherName': teacherName,
      'teacherId': teacherId,
      'sentAt': sentAt.toIso8601String(),
    };
  }
  
  factory NotificationPayloadModel.fromMap(Map<String, dynamic> map) {
    return NotificationPayloadModel(
      title: map['title'] as String,
      body: map['body'] as String,
      teacherName: map['teacherName'] as String,
      teacherId: map['teacherId'] as String,
      sentAt: DateTime.parse(map['sentAt'] as String),
    );
  }
}
```


### 3. NotificationLogModel

نموذج سجل الإشعار المحفوظ في Firestore:

```dart
class NotificationLogModel extends Equatable {
  final String id;              // Firestore document ID
  final String teacherId;
  final String teacherName;
  final String message;
  final String targetAudience;  // "all" or "my_students"
  final int recipientCount;
  final DateTime sentAt;
  
  const NotificationLogModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.message,
    required this.targetAudience,
    required this.recipientCount,
    required this.sentAt,
  });
  
  factory NotificationLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationLogModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      teacherName: data['teacherName'] as String,
      message: data['message'] as String,
      targetAudience: data['targetAudience'] as String,
      recipientCount: data['recipientCount'] as int,
      sentAt: (data['sentAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'teacherName': teacherName,
      'message': message,
      'targetAudience': targetAudience,
      'recipientCount': recipientCount,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }
  
  // Helper getters
  String get audienceLabel => targetAudience == 'all' 
      ? 'لكل الطلبة' 
      : 'لطلابي فقط';
  
  String get messagePreview => message.length > 50 
      ? '${message.substring(0, 50)}...' 
      : message;
}
```

**Firestore Collection Structure (notification_logs):**
```json
{
  "id": "log123",
  "teacherId": "teacher123",
  "teacherName": "أحمد محمود",
  "message": "تم تحديث جدول الامتحانات...",
  "targetAudience": "my_students",
  "recipientCount": 45,
  "sentAt": Timestamp
}
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### PBT Applicability Assessment

This feature **IS appropriate for property-based testing** because:
- It contains business logic (role-based subscription, form validation, routing logic, token management)
- It has data models with serialization (UserModel, NotificationPayloadModel, NotificationLogModel)
- It has universal properties that should hold across inputs (validation rules, routing decisions, payload completeness)
- The logic is testable without expensive external calls (can use mocks for FCM/Firestore)

However, some aspects are **NOT suitable for PBT**:
- Firebase integration (Cloud Functions, FCM SDK) → Use integration tests
- UI rendering and layout → Use widget tests and examples
- Android notification system behavior → Use manual testing
- One-time setup (permissions) → Use example tests

### Reflection on Properties

After analyzing all acceptance criteria through prework, I identified testable properties and consolidated redundant ones:

**Consolidated Properties:**
- Requirements 3.1, 3.2, 3.3 → Combined into Property 1 (role-based subscription logic)
- Requirements 2.1, 3.1, 3.2, 3.3 → Combined into Property 1 (students subscribe, others don't)
- Requirements 5.4, 5.5 → Combined into Property 2 (form validation state)
- Requirements 6.1, 6.2 → Combined into Property 3 (audience-based routing)
- Requirements 6.3, 6.4, 6.5 → Combined into Property 4 (payload completeness)
- Requirements 7.2, 7.3, 7.4, 7.5 → Combined into Property 5 (notification display)
- Requirements 11.1, 11.2, 11.3, 11.4 → Combined into Property 8 (error logging)

**Properties Excluded (Not Suitable for PBT):**
- UI element presence and navigation (4.1-4.4, 5.1-5.3, 14.1-14.7) → Widget tests
- Specific error scenarios (1.4, 2.5, 10.1-10.4) → Unit tests
- Cloud Function behavior (12.1-12.7) → Integration tests
- Android notification interactions (7.6-7.7, 8.1-8.5, 9.1-9.4) → Integration/manual tests

### Property 1: Role-Based Topic Subscription

*For any* user with a defined role (student, teacher, or admin), when the user logs in, the FCM service SHALL subscribe to topics if and only if the user is a student, AND SHALL subscribe to the correct topics (all_students for all students, plus teacher-specific topics if the student is linked to teachers).

**Validates: Requirements 2.1, 3.1, 3.2, 3.3**

### Property 2: Form Validation State

*For any* notification form state (audience selection + message content), the send button SHALL be enabled if and only if both (1) a target audience is selected AND (2) the message content is non-empty and contains non-whitespace characters.

**Validates: Requirements 5.4, 5.5**

### Property 3: Message Length Validation

*For any* message content string, if the character count exceeds 500, the validation SHALL fail and a warning message SHALL be displayed.

**Validates: Requirements 5.6**

### Property 4: Audience-Based Topic Routing

*For any* notification send request with a specified target audience, the selected topic SHALL be "all_students" if and only if audience is "all", OR "teacher_{teacherId}" if and only if audience is "my_students".

**Validates: Requirements 6.1, 6.2**

### Property 5: Notification Payload Completeness

*For any* notification being prepared for sending, the payload SHALL contain all required fields: application name ("ProfZone"), teacher name, message content, teacher ID, and timestamp—and no required field SHALL be null or empty.

**Validates: Requirements 6.3, 6.4, 6.5**

### Property 6: Notification Display Completeness

*For any* received notification payload, when formatted for display, the formatted notification SHALL include the application name as title, teacher name as subtitle, message content as body, and application icon reference.

**Validates: Requirements 7.2, 7.3, 7.4, 7.5**

### Property 7: User Model Serialization Round-Trip

*For any* valid UserModel instance (including those with fcmToken set, with fcmToken as null, and with fcmToken absent), serializing to Firestore format and then deserializing SHALL produce a UserModel equivalent to the original.

**Validates: Requirements 1.3**

### Property 8: Token Update Detection

*For any* pair of FCM tokens (old token, new token), the token update logic SHALL correctly identify whether an update is needed: update required if tokens differ or if new token is non-null and old token is null, no update if both are identical.

**Validates: Requirements 1.2**

### Property 9: Subscription Round-Trip

*For any* student-teacher pair, linking the student to the teacher and then immediately unlinking SHALL result in the subscription state returning to the original state (subscribed to all_students only, not subscribed to the teacher-specific topic).

**Validates: Requirements 2.2, 2.3**

### Property 10: Logout Token Cleanup

*For any* user with a non-null fcmToken, when the user logs out, the fcmToken field SHALL be set to null in the user's Firestore document.

**Validates: Requirements 1.5**

### Property 11: Notification Log Completeness

*For any* successfully sent notification, the saved log record SHALL contain all required fields (teacherId, teacherName, message, targetAudience, recipientCount, sentAt), and each field SHALL contain valid non-null data.

**Validates: Requirements 13.3, 13.4**

### Property 12: Error Logging Context

*For any* error that occurs in FCM operations (subscription failure, token save failure, or notification send failure), the error log SHALL include contextual information appropriate to the operation: userId for token operations, userId + topic name for subscription operations, and teacherId + target audience for send operations.

**Validates: Requirements 11.1, 11.2, 11.3, 11.4**

### Property 13: Error Message Localization

*For any* user-facing error message generated by the notification system, the message SHALL be in Arabic (not English or any other language).

**Validates: Requirements 11.5**

### Property 14: Notification Format Consistency

*For any* two notifications (one received in foreground, one received in background), when both are formatted for display, they SHALL use the same format structure (same fields in same positions with same styling).

**Validates: Requirements 9.2**


## Error Handling

### Error Types

النظام يستخدم نمط `Either<Failure, Success>` من مكتبة dartz لمعالجة الأخطاء:

```dart
// core/errors/failures.dart - extend existing
class NotificationFailure extends Failure {
  const NotificationFailure(super.message);
}

class FCMFailure extends Failure {
  const FCMFailure(super.message);
}
```

### Error Scenarios and Handling

#### 1. Permission Denied
**السيناريو:** المستخدم يرفض إذن الإشعارات

**المعالجة:**
- تسجيل الرفض في AppLogger
- عدم حفظ device token
- السماح بالاستمرار في استخدام التطبيق بدون إشعارات
- عدم عرض رسالة خطأ للمستخدم

```dart
try {
  final permission = await messaging.requestPermission();
  if (permission.authorizationStatus == AuthorizationStatus.denied) {
    AppLogger.log('User denied notification permission');
    return; // Continue without notifications
  }
} catch (e) {
  AppLogger.error('Permission request failed', error: e);
}
```

#### 2. Token Retrieval Failure
**السيناريو:** فشل الحصول على device token من FCM

**المعالجة:**
- تسجيل الخطأ مع userId
- عدم إيقاف عملية تسجيل الدخول
- إعادة المحاولة عند فتح التطبيق التالي

```dart
try {
  final token = await messaging.getToken();
  if (token == null) {
    AppLogger.warning('FCM token is null for user: $userId');
    return;
  }
  await _saveTokenToFirestore(userId, token);
} catch (e) {
  AppLogger.error(
    'Failed to get FCM token for user: $userId',
    error: e,
  );
  // Don't block login
}
```

#### 3. Topic Subscription Failure
**السيناريو:** فشل الاشتراك في topic

**المعالجة:**
- تسجيل الخطأ مع userId, topic name
- جدولة إعادة محاولة عند فتح التطبيق التالي
- عدم عرض خطأ للمستخدم

```dart
try {
  await messaging.subscribeToTopic(topic);
  AppLogger.log('Subscribed to topic: $topic for user: $userId');
} catch (e) {
  AppLogger.error(
    'Failed to subscribe to topic: $topic for user: $userId',
    error: e,
  );
  // Schedule retry on next app open
  await _scheduleSubscriptionRetry(userId, topic);
}
```


#### 4. Notification Send Failure
**السيناريو:** فشل إرسال الإشعار عبر Cloud Function

**المعالجة:**
- تسجيل الخطأ مع teacherId, target topic, error message
- عرض رسالة خطأ بالعربية للمدرس: "فشل إرسال الإشعار. يرجى المحاولة مرة أخرى"
- السماح بإعادة المحاولة

```dart
try {
  final result = await cloudFunctions.call('sendNotification', params);
  return Right(result['recipientCount'] as int);
} catch (e) {
  AppLogger.error(
    'Failed to send notification - Teacher: $teacherId, '
    'Target: $targetAudience',
    error: e,
  );
  return const Left(
    NotificationFailure('فشل إرسال الإشعار. يرجى المحاولة مرة أخرى')
  );
}
```

#### 5. Network Failure
**السيناريو:** لا يوجد اتصال بالإنترنت

**المعالجة:**
- عرض رسالة خطأ: "لا يوجد اتصال بالإنترنت"
- منع محاولات الإرسال

```dart
if (!await networkInfo.isConnected) {
  return const Left(
    NetworkFailure('لا يوجد اتصال بالإنترنت')
  );
}
```

#### 6. Cloud Function Authentication Failure
**السيناريو:** المستدعي ليس مدرساً أو انتهت صلاحية token

**المعالجة:**
- Cloud Function يرجع خطأ 403
- عرض رسالة: "غير مصرح لك بإرسال الإشعارات"
- تسجيل الخطأ

### Logging Strategy

استخدام AppLogger الموجود في المشروع لتسجيل جميع الأحداء والأخطاء:

```dart
// Success logging
AppLogger.log('FCM token saved for user: $userId');
AppLogger.log('Subscribed to topic: $topic');
AppLogger.log('Notification sent successfully - Recipients: $count');

// Error logging
AppLogger.error('Operation failed', error: e, stackTrace: st);
AppLogger.warning('Token is null for user: $userId');
```

**متطلبات السجل:**
- جميع رسائل الخطأ المعروضة للمستخدم يجب أن تكون بالعربية
- سجلات النظام (AppLogger) يمكن أن تكون بالإنجليزية
- كل خطأ يجب أن يحتوي على السياق الكافي (userId, topic, operation)


## Testing Strategy

### Overview

النظام يتطلب استراتيجية اختبار متعددة المستويات تجمع بين:
1. **Property-Based Tests**: لاختبار الخصائص العامة عبر مدخلات متنوعة
2. **Unit Tests**: لاختبار سيناريوهات محددة وحالات الحد
3. **Widget Tests**: لاختبار واجهات المستخدم والتفاعلات
4. **Integration Tests**: لاختبار التكامل مع Firebase وCloud Functions

### Property-Based Testing

استخدام مكتبة **`test`** مع **custom generators** لـ property-based testing في Dart.

**Configuration:**
- Minimum 100 iterations per property test
- Each test tagged with property reference from design document

**Property Test Implementation:**

```dart
// test/features/notifications/property_tests/notification_properties_test.dart

import 'package:test/test.dart';
import 'package:mallawistudy/features/auth/data/models/user_model.dart';
import 'package:mallawistudy/features/notifications/data/models/notification_payload_model.dart';

// Custom generators
class UserModelGenerator {
  static UserModel generate({required UserRole role, String? fcmToken}) {
    // Generate random user with specified role and optional token
  }
}

class NotificationGenerator {
  static NotificationPayloadModel generate({
    required String teacherName,
    String? message,
  }) {
    // Generate random notification payload
  }
}

void main() {
  group('Notification System Properties', () {
    test('Property 1: Role-Based Topic Subscription', () {
      // Feature: firebase-notifications-system
      // Property 1: For any user with role and auth state...
      
      for (int i = 0; i < 100; i++) {
        final role = i % 3 == 0 ? UserRole.student 
                   : i % 3 == 1 ? UserRole.teacher 
                   : UserRole.admin;
        
        final user = UserModelGenerator.generate(role: role);
        final shouldSubscribe = role == UserRole.student;
        
        // Test subscription logic
        expect(
          FCMService.shouldSubscribeToTopics(user),
          equals(shouldSubscribe),
        );
      }
    });
    
    test('Property 7: User Model Serialization Round-Trip', () {
      // Feature: firebase-notifications-system
      // Property 7: For any valid UserModel instance...
      
      for (int i = 0; i < 100; i++) {
        final hasToken = i % 2 == 0;
        final user = UserModelGenerator.generate(
          role: UserRole.student,
          fcmToken: hasToken ? 'token_$i' : null,
        );
        
        // Serialize to Firestore
        final firestoreData = user.toFirestore();
        
        // Deserialize back
        final reconstructed = UserModel.fromFirestore(
          MockDocumentSnapshot(user.id, firestoreData),
        );
        
        // Verify round-trip
        expect(reconstructed, equals(user));
        expect(reconstructed.fcmToken, equals(user.fcmToken));
      }
    });
  });
}
```


### Unit Testing

**Focus Areas:**
- Business logic في Cubits
- Data model transformations
- Validation logic
- Error handling scenarios

**Example Unit Tests:**

```dart
// test/features/notifications/cubit/notification_cubit_test.dart

void main() {
  late NotificationCubit cubit;
  late MockNotificationRepository mockRepository;

  setUp(() {
    mockRepository = MockNotificationRepository();
    cubit = NotificationCubit(repository: mockRepository);
  });

  group('NotificationCubit', () {
    test('should emit [Sending, Sent] when sendNotification succeeds', () async {
      // Arrange
      when(() => mockRepository.sendNotification(any()))
          .thenAnswer((_) async => const Right(45));

      // Assert later
      expectLater(
        cubit.stream,
        emitsInOrder([
          isA<NotificationSending>(),
          isA<NotificationSent>()
              .having((s) => s.recipientCount, 'recipientCount', 45),
        ]),
      );

      // Act
      await cubit.sendNotification(
        teacherId: 'teacher123',
        teacherName: 'أحمد',
        message: 'test message',
        targetAudience: 'all',
      );
    });

    test('should emit [Sending, Error] when sendNotification fails', () async {
      // Arrange
      when(() => mockRepository.sendNotification(any()))
          .thenAnswer((_) async => const Left(
                NotificationFailure('فشل الإرسال'),
              ));

      // Assert later
      expectLater(
        cubit.stream,
        emitsInOrder([
          isA<NotificationSending>(),
          isA<NotificationError>()
              .having((s) => s.message, 'message', 'فشل الإرسال'),
        ]),
      );

      // Act
      await cubit.sendNotification(
        teacherId: 'teacher123',
        teacherName: 'أحمد',
        message: 'test message',
        targetAudience: 'all',
      );
    });
  });
}
```


### Widget Testing

**Focus Areas:**
- UI element presence and visibility
- Form validation
- User interactions
- State-based UI updates

**Example Widget Tests:**

```dart
// test/features/notifications/presentation/screens/send_notification_screen_test.dart

void main() {
  group('SendNotificationScreen', () {
    testWidgets('should show send button disabled when no audience selected',
        (tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => NotificationCubit(repository: mockRepository),
            child: const SendNotificationScreen(),
          ),
        ),
      );

      // Act - enter message but don't select audience
      await tester.enterText(
        find.byType(TextField),
        'Test message',
      );
      await tester.pump();

      // Assert
      final sendButton = find.text('إرسال');
      expect(sendButton, findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(sendButton).enabled,
        isFalse,
      );
    });

    testWidgets('should show warning when message exceeds 500 characters',
        (tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => NotificationCubit(repository: mockRepository),
            child: const SendNotificationScreen(),
          ),
        ),
      );

      // Act - enter long message
      final longMessage = 'a' * 501;
      await tester.enterText(
        find.byType(TextField),
        longMessage,
      );
      await tester.pump();

      // Assert
      expect(
        find.text('الحد الأقصى 500 حرف'),
        findsOneWidget,
      );
    });

    testWidgets('should navigate to history screen when history button tapped',
        (tester) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => NotificationCubit(repository: mockRepository),
            child: const SendNotificationScreen(),
          ),
          routes: {
            '/history': (_) => const NotificationHistoryScreen(),
          },
        ),
      );

      // Act
      await tester.tap(find.text('السجل'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(NotificationHistoryScreen), findsOneWidget);
    });
  });
}
```


### Integration Testing

**Focus Areas:**
- Firebase Messaging integration
- Cloud Functions calls
- Firestore reads/writes
- Auth state integration

**Integration Test Strategy:**

1. **Mock Firebase Services**: استخدام `fake_cloud_firestore` و mock للـ Cloud Functions
2. **Real FCM Testing**: اختبار يدوي على أجهزة حقيقية
3. **End-to-End Scenarios**: اختبار التدفقات الكاملة

**Example Integration Test:**

```dart
// integration_test/notifications_integration_test.dart

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Notifications Integration Tests', () {
    testWidgets('should save FCM token on login and subscribe to topics',
        (tester) async {
      // Arrange
      final mockFirestore = FakeFirebaseFirestore();
      final mockMessaging = MockFirebaseMessaging();
      
      when(() => mockMessaging.getToken())
          .thenAnswer((_) async => 'test_token_123');
      when(() => mockMessaging.subscribeToTopic(any()))
          .thenAnswer((_) async => {});

      // Act - simulate login
      final user = UserModel(
        id: 'student123',
        email: 'student@test.com',
        name: 'Test Student',
        role: UserRole.student,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      await FCMService.instance.handleAuthStateChange(user);
      await tester.pumpAndSettle();

      // Assert - verify token saved
      final userDoc = await mockFirestore
          .collection('users')
          .doc('student123')
          .get();
      expect(userDoc.data()?['fcmToken'], equals('test_token_123'));

      // Assert - verify topic subscription
      verify(() => mockMessaging.subscribeToTopic('all_students')).called(1);
    });

    testWidgets('should send notification via Cloud Function', (tester) async {
      // Arrange
      final mockFunctions = MockFirebaseFunctions();
      when(() => mockFunctions.httpsCallable('sendNotification').call(any()))
          .thenAnswer((_) async => {
                'success': true,
                'recipientCount': 45,
              });

      // Act
      final repository = NotificationRepositoryImpl(
        remoteDataSource: NotificationRemoteDataSourceImpl(
          functions: mockFunctions,
        ),
      );
      
      final result = await repository.sendNotification(
        teacherId: 'teacher123',
        teacherName: 'أحمد',
        message: 'test notification',
        targetAudience: 'all',
      );

      // Assert
      expect(result.isRight(), isTrue);
      result.fold(
        (failure) => fail('Should not fail'),
        (count) => expect(count, equals(45)),
      );
    });
  });
}
```

### Test Coverage Goals

- **Overall Coverage**: > 80%
- **Business Logic (Cubits)**: > 90%
- **Data Models**: 100% (serialization/deserialization)
- **UI Widgets**: > 70%
- **Integration**: Key user flows covered


## Firebase Cloud Function Design

### Function Structure

```
functions/
├── src/
│   ├── notifications/
│   │   ├── sendNotification.ts
│   │   └── types.ts
│   └── index.ts
├── package.json
└── tsconfig.json
```

### Function: sendNotification

**Path:** `functions/src/notifications/sendNotification.ts`

**Trigger:** HTTPS Callable Function

**Authentication:** Required (Firebase Auth)

**Parameters:**
```typescript
interface SendNotificationParams {
  teacherId: string;        // معرف المدرس
  teacherName: string;      // اسم المدرس
  message: string;          // محتوى الإشعار
  targetAudience: 'all' | 'my_students';  // الجمهور المستهدف
}
```

**Response:**
```typescript
interface SendNotificationResponse {
  success: boolean;
  recipientCount?: number;  // عدد الأجهزة المستهدفة
  error?: string;           // رسالة الخطأ إذا فشل
}
```

**Implementation:**

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export const sendNotification = functions.https.onCall(
  async (data: SendNotificationParams, context) => {
    // 1. Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'يجب تسجيل الدخول لإرسال الإشعارات'
      );
    }

    // 2. Verify teacher role
    const userId = context.auth.uid;
    const userDoc = await admin
      .firestore()
      .collection('users')
      .doc(userId)
      .get();

    if (!userDoc.exists || userDoc.data()?.role !== 'teacher') {
      throw new functions.https.HttpsError(
        'permission-denied',
        'غير مصرح لك بإرسال الإشعارات'
      );
    }

    // 3. Validate parameters
    const { teacherId, teacherName, message, targetAudience } = data;

    if (!teacherId || !teacherName || !message || !targetAudience) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'معاملات غير صالحة'
      );
    }

    if (message.length > 500) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'الحد الأقصى للرسالة 500 حرف'
      );
    }

    // 4. Determine target topic
    const topic =
      targetAudience === 'all'
        ? 'all_students'
        : `teacher_${teacherId}`;

    // 5. Prepare notification payload
    const payload: admin.messaging.Message = {
      topic: topic,
      notification: {
        title: 'ProfZone',
        body: message,
      },
      data: {
        teacherName: teacherName,
        teacherId: teacherId,
        sentAt: new Date().toISOString(),
      },
      android: {
        notification: {
          icon: 'ic_notification',
          color: '#1976D2',
          sound: 'default',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
          },
        },
      },
    };

    try {
      // 6. Send notification via FCM
      const response = await admin.messaging().send(payload);

      // 7. Log to Firestore
      await admin
        .firestore()
        .collection('notification_logs')
        .add({
          teacherId,
          teacherName,
          message,
          targetAudience,
          recipientCount: 1, // Topic-based sending doesn't return exact count
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
        });

      // 8. Return success
      return {
        success: true,
        recipientCount: 1, // Placeholder - actual count not available
      };
    } catch (error) {
      console.error('Failed to send notification:', error);
      throw new functions.https.HttpsError(
        'internal',
        'فشل إرسال الإشعار'
      );
    }
  }
);
```

### Security Rules

**Firestore Security Rules for notification_logs:**

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /notification_logs/{logId} {
      // Teachers can read their own logs
      allow read: if request.auth != null 
                  && request.auth.uid == resource.data.teacherId;
      
      // Only Cloud Functions can write
      allow write: if false;
    }
  }
}
```


## Implementation Details

### FCMService Implementation

**Location:** `lib/core/services/fcm_service.dart`

**Key Methods:**

```dart
class FCMService {
  static final FCMService instance = FCMService._();
  FCMService._();
  
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Initialize FCM and request permissions
  Future<void> initialize() async {
    // Request permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      AppLogger.log('User granted notification permission');
    } else {
      AppLogger.log('User declined notification permission');
      return;
    }
    
    // Get initial token
    final token = await _messaging.getToken();
    if (token != null) {
      AppLogger.log('FCM Token obtained: ${token.substring(0, 10)}...');
    }
    
    // Listen for token refresh
    _messaging.onTokenRefresh.listen(_handleTokenRefresh);
  }
  
  /// Handle auth state changes (login/logout)
  Future<void> handleAuthStateChange(UserModel? user) async {
    if (user == null) {
      // User logged out - cleanup
      await _handleLogout();
    } else {
      // User logged in - setup
      await _handleLogin(user);
    }
  }
  
  /// Handle user login
  Future<void> _handleLogin(UserModel user) async {
    try {
      // Get and save token
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveTokenToFirestore(user.id, token);
      }
      
      // Subscribe to topics for students
      if (user.isStudent) {
        await _subscribeToStudentTopics(user.id);
      }
    } catch (e, st) {
      AppLogger.error('Failed to handle login', error: e, stackTrace: st);
      // Don't block login
    }
  }
  
  /// Handle user logout
  Future<void> _handleLogout() async {
    try {
      // Get current user ID before logout
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;
      
      // Clear token from Firestore
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': null,
      });
      
      // Unsubscribe from all topics
      // Note: We need to know which topics to unsubscribe from
      // This requires storing subscription state locally or in Firestore
      await _unsubscribeFromAllTopics(userId);
      
    } catch (e, st) {
      AppLogger.error('Failed to handle logout', error: e, stackTrace: st);
    }
  }
  
  /// Save token to Firestore
  Future<void> _saveTokenToFirestore(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppLogger.log('FCM token saved for user: $userId');
    } catch (e, st) {
      AppLogger.error(
        'Failed to save FCM token for user: $userId',
        error: e,
        stackTrace: st,
      );
      throw FCMException('Failed to save token');
    }
  }
  
  /// Subscribe to student topics
  Future<void> _subscribeToStudentTopics(String studentId) async {
    try {
      // Subscribe to all_students
      await _messaging.subscribeToTopic('all_students');
      AppLogger.log('Subscribed to all_students topic');
      
      // Subscribe to teacher topics if student is linked
      // This should be called from the student linking logic
      
    } catch (e, st) {
      AppLogger.error(
        'Failed to subscribe to topics for student: $studentId',
        error: e,
        stackTrace: st,
      );
      // Schedule retry
      await _scheduleSubscriptionRetry(studentId);
    }
  }
  
  /// Subscribe to specific teacher topic (called when student links to teacher)
  Future<void> subscribeToTeacherTopic(String teacherId) async {
    try {
      final topic = 'teacher_$teacherId';
      await _messaging.subscribeToTopic(topic);
      AppLogger.log('Subscribed to topic: $topic');
    } catch (e, st) {
      AppLogger.error(
        'Failed to subscribe to teacher topic: $teacherId',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }
  
  /// Unsubscribe from specific teacher topic (called when student unlinks)
  Future<void> unsubscribeFromTeacherTopic(String teacherId) async {
    try {
      final topic = 'teacher_$teacherId';
      await _messaging.unsubscribeFromTopic(topic);
      AppLogger.log('Unsubscribed from topic: $topic');
    } catch (e, st) {
      AppLogger.error(
        'Failed to unsubscribe from teacher topic: $teacherId',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }
  
  /// Unsubscribe from all topics
  Future<void> _unsubscribeFromAllTopics(String userId) async {
    try {
      // Unsubscribe from all_students
      await _messaging.unsubscribeFromTopic('all_students');
      
      // Note: We don't know which teacher topics to unsubscribe from
      // Options:
      // 1. Store subscriptions in Firestore/local storage
      // 2. Query student's teachers and unsubscribe
      // 3. Accept that old subscriptions remain (tokens become invalid anyway)
      
      AppLogger.log('Unsubscribed from topics for user: $userId');
    } catch (e, st) {
      AppLogger.error(
        'Failed to unsubscribe from topics',
        error: e,
        stackTrace: st,
      );
    }
  }
  
  /// Handle token refresh
  void _handleTokenRefresh(String newToken) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _saveTokenToFirestore(userId, newToken);
    }
  }
  
  /// Schedule subscription retry for next app open
  Future<void> _scheduleSubscriptionRetry(String userId) async {
    // Store retry flag in local storage
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pending_subscription_$userId', true);
  }
  
  /// Check and process pending subscriptions
  Future<void> processPendingSubscriptions(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final hasPending = prefs.getBool('pending_subscription_$userId') ?? false;
    
    if (hasPending) {
      await _subscribeToStudentTopics(userId);
      await prefs.remove('pending_subscription_$userId');
    }
  }
}
```

