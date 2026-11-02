# حالة تنفيذ ميزة Offline-First Groups & Bulk Sync

## ✅ المكتمل (Core Implementation)

### 1. Database Layer
- ✅ إضافة جدول `groups_cache` إلى قاعدة البيانات (schema version 3)
- ✅ إضافة indexes للأداء (teacher_id, day_of_week, is_active)
- ✅ Migration logic من version 2 إلى 3
- ✅ تم تشغيل build_runner بنجاح

### 2. Data Sources
- ✅ `GroupsLocalDataSource` - للتعامل مع الكاش المحلي
  - cacheGroups() - تخزين مجموعات
  - getTodayGroups() - جلب حصص اليوم
  - hasCachedGroups() - التحقق من وجود كاش
- ✅ تحديث `AttendanceLocalDataSource`
  - getUnsyncedCount() - عدد الجلسات غير المزامنة فقط (بدون السجلات)

### 3. Repository Layer
- ✅ تحديث `GroupsRepository` مع offline-first loading
  - getTodayGroups() - استراتيجية: cache first, background refresh
  - hasCachedData() - التحقق من وجود بيانات محلية
  - _refreshCacheInBackground() - تحديث صامت في الخلفية

### 4. Services
- ✅ `BulkSyncService` - مزامنة جماعية للجلسات
  - syncAllSessions() - مع progress callback
  - SyncResult model - نتيجة المزامنة مع تفاصيل النجاح/الفشل
  - Atomic increment لـ attendanceCount
  - Duplicate prevention
  - Continue-on-error للمزامنة الجزئية

### 5. Dependency Injection
- ✅ إضافة GroupsLocalDataSource
- ✅ إضافة BulkSyncService
- ✅ تحديث GroupsRepository مع localDataSource

## 🔄 قيد التنفيذ (UI Layer)

### المتبقي للتنفيذ الكامل:

#### 1. State Management Updates
- ⏳ تحديث AttendanceState لإضافة:
  - `unsyncedCount: int`
  - `isSyncing: bool`
  - `lastSyncResult: SyncResult?`
  
- ⏳ إضافة methods للـ AttendanceCubit:
  - `loadUnsyncedCount()`
  - `bulkSyncSessions()` - استخدام BulkSyncService
  - Integration مع BulkSyncService

#### 2. UI Widgets
- ⏳ `SyncBadgeWidget` - Badge للمزامنة في AppBar
  - عرض العدد غير المزامن
  - Loading indicator أثناء المزامنة
  - إخفاء عند 0

- ⏳ `SyncProgressDialog` - Dialog للتقدم
  - "جاري المزامنة... (X من Y)"
  - Progress bar
  - Auto-dismiss بعد النجاح
  - رسائل حسب النتيجة (نجاح/جزئي/فشل)

#### 3. Groups Cubit Updates
- ⏳ إضافة `loadTodayGroups(dayOfWeek)` method
- ⏳ تحويل اسم اليوم للعربية ("السبت", "الأحد"...)
- ⏳ State management لحالات الكاش

#### 4. UI Screens Updates
- ⏳ تحديث `TeacherDashboardScreen`:
  - إضافة Sync Badge Widget للـ AppBar
  - Tab جديد "حصص اليوم"
  - Empty state: "لا توجد بيانات محلية"
  - Empty state: "لا توجد حصص مجدولة لهذا اليوم"

- ⏳ تحديث `GroupsListScreen`:
  - عرض حصص اليوم من الكاش
  - Loading states
  - Network check قبل المزامنة

## 📋 التعليمات للإكمال

### الخطوة 1: تحديث AttendanceState
```dart
// في attendance_state.dart
class AttendanceState {
  final int unsyncedCount;
  final bool isSyncing;
  final SyncResult? lastSyncResult;
  // ... باقي الحقول
}
```

### الخطوة 2: إضافة methods للـ AttendanceCubit
```dart
Future<void> loadUnsyncedCount() async {
  final count = await repository.getUnsyncedCount();
  count.fold(
    (failure) => emit(state.copyWith(unsyncedCount: 0)),
    (count) => emit(state.copyWith(unsyncedCount: count)),
  );
}

Future<void> bulkSyncSessions() async {
  emit(state.copyWith(isSyncing: true));
  
  try {
    final bulkSyncService = getIt<BulkSyncService>();
    final result = await bulkSyncService.syncAllSessions(
      onProgress: (synced, total) {
        // Update progress
      },
    );
    
    emit(state.copyWith(
      isSyncing: false,
      lastSyncResult: result,
      unsyncedCount: result.failedCount,
    ));
  } catch (e) {
    emit(state.copyWith(
      isSyncing: false,
      error: e.toString(),
    ));
  }
}
```

### الخطوة 3: إنشاء SyncBadgeWidget
ملف جديد: `lib/features/attendance/presentation/widgets/sync_badge_widget.dart`

### الخطوة 4: إنشاء SyncProgressDialog
ملف جديد: `lib/features/attendance/presentation/widgets/sync_progress_dialog.dart`

### الخطوة 5: تحديث GroupsCubit
إضافة method `loadTodayGroups()` يستخدم `repository.getTodayGroups()`

### الخطوة 6: UI Integration
- إضافة SyncBadgeWidget للـ AppBar في Teacher Dashboard
- إضافة tab "حصص اليوم" 
- ربط onPressed مع bulkSyncSessions()

## 🧪 الاختبار

بعد إكمال التنفيذ، اختبر:
1. ✅ التأكد من إنشاء الجدول الجديد (groups_cache)
2. ⏳ فتح التطبيق بدون إنترنت - يجب عرض الحصص المحفوظة
3. ⏳ إنشاء جلسة جديدة أوفلاين - Badge يزيد
4. ⏳ الضغط على المزامنة - Progress dialog يظهر
5. ⏳ المزامنة الناجحة - Badge يصبح 0
6. ⏳ قطع الإنترنت أثناء المزامنة - Partial sync handling

## 📝 ملاحظات مهمة

- ✅ Database schema version الآن 3
- ✅ الكاش يتم تحديثه تلقائياً في الخلفية عند الاتصال
- ✅ Atomic increment يمنع data inconsistency
- ✅ Duplicate prevention للسجلات
- ⚠️ تأكد من استدعاء `loadUnsyncedCount()` في initState للشاشات المطلوبة
- ⚠️ استخدم `getIt<BulkSyncService>()` للوصول للـ service

## 🚀 الأولويات

1. **عالية**: تحديث State & Cubit (يؤثر على كل شيء)
2. **عالية**: SyncBadgeWidget (مطلوب للمستخدم)
3. **متوسطة**: SyncProgressDialog (UX enhancement)
4. **متوسطة**: GroupsCubit updates (offline viewing)
5. **منخفضة**: Empty states & polish

## ✨ المزايا المكتملة

- ✅ الحصص تُحفظ محلياً تلقائياً
- ✅ يمكن أخذ الحضور بدون إنترنت
- ✅ المزامنة الجماعية لكل الجلسات غير المزامنة
- ✅ Continue-on-error للمزامنة الجزئية
- ✅ Background refresh للكاش
- ✅ Atomic counters في Firestore
