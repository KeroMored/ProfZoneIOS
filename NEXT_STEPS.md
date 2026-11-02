# خطوات الإكمال - ميزة Offline-First Groups & Bulk Sync

## ✅ ما تم إنجازه

### 1. Database & Core Layer (100%)
- ✅ جدول `groups_cache` في قاعدة البيانات
- ✅ Migration من version 2 إلى 3
- ✅ Indexes للأداء
- ✅ Build runner executed successfully

### 2. Data Layer (100%)
- ✅ `GroupsLocalDataSource` - التعامل مع الكاش
- ✅ `GroupsRepository` - Offline-first strategy
- ✅ `BulkSyncService` - مزامنة جماعية
- ✅ `AttendanceLocalDataSource` updates
- ✅ Dependency Injection - كل الـ services مسجلة

### 3. Utilities (100%)
- ✅ `ArabicDateUtils` - تحويل أيام الأسبوع للعربية
- ✅ `SyncBadgeWidget` - Badge للمزامنة
- ✅ `SyncProgressDialog` - Dialog تقدم المزامنة

### 4. Cubit Updates (100%)
- ✅ `GroupsCubit.loadTodayGroups()` - جلب حصص اليوم
- ✅ `GroupsCubit.checkCachedData()` - التحقق من الكاش

## 🔄 المتبقي للإكمال الكامل

### المرحلة 1: تحديث AttendanceCubit (مهم جداً)

يجب إضافة هذه الـ methods في `lib/features/attendance/presentation/cubit/attendance_cubit.dart`:

```dart
import '../../domain/services/bulk_sync_service.dart';
import '../../../../core/di/injection.dart';

// في AttendanceCubit class:

/// Load unsynced sessions count
Future<void> loadUnsyncedCount() async {
  final count = await _getUnsyncedCount();
  // Update state with count
  // Note: قد تحتاج تحديث AttendanceState لإضافة unsyncedCount field
}

/// Bulk sync all unsynced sessions
Future<void> bulkSyncSessions(BuildContext context) async {
  if (!await networkInfo.isConnected) {
    emit(const AttendanceError('لا يوجد اتصال بالإنترنت'));
    return;
  }

  try {
    final bulkSyncService = getIt<BulkSyncService>();
    
    int currentProgress = 0;
    int totalSessions = 0;

    // Show progress dialog
    final result = await bulkSyncService.syncAllSessions(
      onProgress: (synced, total) {
        currentProgress = synced;
        totalSessions = total;
        
        // Update dialog
        if (context.mounted) {
          // Update progress in dialog
        }
      },
    );

    // Show result
    if (context.mounted) {
      SyncProgressDialog.showResult(context, result);
    }

    // Reload unsynced count
    await loadUnsyncedCount();
    
  } catch (e) {
    emit(AttendanceError(e.toString()));
  }
}
```

### المرحلة 2: تحديث UI Screens

#### A. Teacher Dashboard Screen
في `lib/features/home/presentation/screens/teacher_dashboard_screen.dart`:

```dart
import 'package:provider/provider.dart'; // or your state management
import '../../../attendance/presentation/widgets/sync_badge_widget.dart';
import '../../../attendance/presentation/widgets/sync_progress_dialog.dart';

// في AppBar actions:
actions: [
  SyncBadgeWidget(
    onPressed: () async {
      final attendanceCubit = context.read<AttendanceCubit>();
      await attendanceCubit.bulkSyncSessions(context);
    },
  ),
  // ... other actions
],

// في initState:
@override
void initState() {
  super.initState();
  // Load unsynced count
  context.read<AttendanceCubit>().loadUnsyncedCount();
}
```

#### B. Groups List Screen (Today's Sessions Tab)
في `lib/features/groups/presentation/screens/groups_list_screen.dart`:

إضافة Tab جديد "حصص اليوم":

```dart
// في TabBar:
tabs: [
  Tab(text: 'كل المجموعات'),
  Tab(text: 'حصص اليوم'), // ← الـ tab الجديد
],

// في TabBarView:
children: [
  // Existing groups list
  _buildAllGroupsList(),
  
  // New today's sessions tab
  _buildTodaySessionsTab(),
],

Widget _buildTodaySessionsTab() {
  return BlocBuilder<GroupsCubit, GroupsState>(
    builder: (context, state) {
      if (state is GroupsLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      
      if (state is GroupsError) {
        // Empty state handling
        if (state.message.contains('لا توجد بيانات محلية')) {
          return _buildOfflineEmptyState();
        }
        if (state.message.contains('لا توجد حصص مجدولة')) {
          return _buildNoSessionsTodayState();
        }
        return Center(child: Text(state.message));
      }
      
      if (state is GroupsLoaded) {
        if (state.groups.isEmpty) {
          return _buildNoSessionsTodayState();
        }
        
        return ListView.builder(
          itemCount: state.groups.length,
          itemBuilder: (context, index) {
            final group = state.groups[index];
            return GroupCard(group: group); // استخدم الـ widget الموجود
          },
        );
      }
      
      return const SizedBox();
    },
  );
}

Widget _buildOfflineEmptyState() {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.cloud_off, size: 64, color: Colors.grey),
        SizedBox(height: 16),
        Text('لا توجد بيانات محلية'),
        SizedBox(height: 8),
        Text(
          'يرجى الاتصال بالإنترنت لتحميل البيانات',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    ),
  );
}

Widget _buildNoSessionsTodayState() {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.event_busy, size: 64, color: Colors.grey),
        SizedBox(height: 16),
        Text('لا توجد حصص مجدولة لهذا اليوم'),
      ],
    ),
  );
}

// في initState or onTabChanged:
void _onTabChanged() {
  if (tabController.index == 1) { // Today's sessions tab
    final teacherId = getCurrentTeacherId(); // احصل على teacher ID
    context.read<GroupsCubit>().loadTodayGroups(teacherId: teacherId);
  }
}
```

### المرحلة 3: اختبار شامل

#### Test Case 1: Offline Viewing
1. افتح التطبيق مع إنترنت
2. اذهب لصفحة المجموعات
3. أغلق الإنترنت
4. افتح tab "حصص اليوم"
5. **النتيجة المتوقعة**: يعرض الحصص المحفوظة

#### Test Case 2: Create Session Offline
1. أغلق الإنترنت
2. اختر مجموعة من حصص اليوم
3. ابدأ جلسة حضور
4. سجل حضور طلاب
5. **النتيجة المتوقعة**: 
   - الجلسة تُحفظ محلياً
   - Badge يظهر برقم 1

#### Test Case 3: Bulk Sync
1. اصنع 3 جلسات أوفلاين
2. Badge يظهر رقم 3
3. افتح الإنترنت
4. اضغط على زر المزامنة
5. **النتيجة المتوقعة**:
   - Progress dialog يظهر
   - "جاري المزامنة... (1 من 3)"
   - "جاري المزامنة... (2 من 3)"
   - "جاري المزامنة... (3 من 3)"
   - Success message
   - Badge يختفي (0)

#### Test Case 4: Partial Sync
1. اصنع 3 جلسات أوفلاين
2. ابدأ المزامنة
3. أثناء المزامنة، أغلق الإنترنت بسرعة
4. **النتيجة المتوقعة**:
   - Partial sync message: "تم مزامنة X من 3 حصص"
   - Badge يعرض الرقم المتبقي

#### Test Case 5: Background Refresh
1. افتح التطبيق أوفلاين
2. اعرض حصص اليوم (من الكاش)
3. افتح الإنترنت
4. انتظر ثواني
5. **النتيجة المتوقعة**: البيانات تتحدث تلقائياً في الخلفية

## 🔧 ملاحظات مهمة

### إذا واجهت أخطاء:

1. **Build errors**: 
   ```bash
   flutter clean
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```

2. **Import errors**:
   - تأكد من استيراد `bulk_sync_service.dart`
   - تأكد من استيراد `sync_badge_widget.dart`
   - تأكد من استيراد `date_utils_arabic.dart`

3. **State management errors**:
   - قد تحتاج تحديث `AttendanceState` لإضافة حقول جديدة
   - استخدم `copyWith` للتحديثات

### Performance Tips:

- ✅ الكاش يتحدث تلقائياً في الخلفية (لا يزعج المستخدم)
- ✅ Badge count يُحسب من SQLite فقط (سريع)
- ✅ Bulk sync يستخدم batch operations (فعال)
- ✅ Duplicate prevention يمنع البيانات المكررة

## 📞 الدعم

إذا واجهت أي مشاكل:

1. تحقق من ملف `IMPLEMENTATION_STATUS.md` للتفاصيل
2. راجع الـ requirements.md و design.md في `.kiro/specs/`
3. تحقق من الأخطاء في:
   ```bash
   dart analyze
   ```

## 🎯 الهدف النهائي

بعد إكمال كل الخطوات:
- ✅ المعلم يأخذ الحضور بدون إنترنت
- ✅ البيانات تُحفظ محلياً بأمان
- ✅ Badge يعرض عدد الجلسات غير المزامنة
- ✅ مزامنة جماعية بضغطة واحدة
- ✅ Progress feedback واضح
- ✅ Partial sync handling
- ✅ Background refresh تلقائي

---

**ملاحظة**: معظم الكود الأساسي جاهز! المتبقي فقط:
1. دمج SyncBadgeWidget في UI
2. إضافة tab حصص اليوم
3. Calling loadTodayGroups عند فتح الـ tab
4. Testing

حظاً موفقاً! 🚀
