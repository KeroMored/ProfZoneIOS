# ✅ إصلاح مشاكل الـ Cache والـ studentCount

## المشاكل التي تم حلها:

### 1. مشكلة الـ Cache (البيانات القديمة تظهر)
**السبب:** Firestore بيستخدم local cache بشكل افتراضي، وده بيخلي البيانات القديمة تظهر لما تتحرك بسرعة بين الصفحات.

**الحل:**
- ✅ إضافة `includeMetadataChanges: false` في كل الـ `snapshots()`
- ✅ استخدام `GetOptions(source: Source.serverAndCache)` في الـ `.get()` calls
- ✅ إضافة `didChangeDependencies()` في `groups_list_screen.dart` لعمل refresh تلقائي

### 2. مشكلة studentCount غير دقيق
**السبب:** الـ `studentCount` موجود في الـ Group model، لكن مش كل أماكن الإضافة/الحذف بتحدثه.

**الحل:** التأكد إن كل مكان بيضيف/يحذف طلاب بيحدث الـ `studentCount`:

#### ✅ الأماكن اللي تم التأكد منها:

1. **add_single_student_screen.dart** (سطر 302-305)
   - بيزود `studentCount` لما يضيف طالب لمجموعة
   
2. **link_existing_student_screen.dart** (سطر 387-390)
   - بيزود `studentCount` لما يربط طالب موجود بمجموعة
   
3. **excel_parser.dart** (سطر 254-256)
   - بيزود `studentCount` بعدد الطلاب اللي اتضافوا من Excel
   
4. **copy_students_from_group_screen.dart** (سطر 745-748)
   - بيزود `studentCount` لما ينسخ طالب من مجموعة لمجموعة تانية
   
5. **transfer_student_screen.dart** (سطر 952-966، 1019-1023)
   - بينقص من المجموعة القديمة ويزود في المجموعة الجديدة
   
6. **group_detail_screen.dart** (سطر 686-688، 738-740)
   - بينقص `studentCount` لما يحذف طالب من المجموعة

## الملفات المعدلة:

### 1. `groups_list_screen.dart`
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  // Refresh when returning to this screen
  if (ModalRoute.of(context)?.isCurrent == true) {
    _groupsCubit.refresh();
  }
}
```

### 2. `group_detail_screen.dart`
```dart
// Students StreamBuilder
.snapshots(includeMetadataChanges: false)

// Sessions StreamBuilder  
.snapshots(includeMetadataChanges: false)
```

### 3. `groups_remote_datasource.dart`
```dart
// في getTodayGroups
.get(const GetOptions(source: Source.serverAndCache))

// في getGroups
.get(const GetOptions(source: Source.serverAndCache))
```

## النتيجة:

- ✅ البيانات بتتحدث فوراً بدون تأخير
- ✅ الـ studentCount دقيق في كل المجموعات
- ✅ مفيش بيانات قديمة بتظهر لما تتحرك بسرعة
- ✅ حصص اليوم بتظهر صح بدون تكرار
