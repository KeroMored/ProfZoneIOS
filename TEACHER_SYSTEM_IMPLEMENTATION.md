# Teacher System Implementation Guide

## ✅ ما تم إنجازه:

### 1. Models مع Relations
- ✅ **GroupModel**: `lib/features/groups/data/models/group_model.dart`
  - Relations: `teacherId` (1-to-many), `studentIds[]` (many-to-many)
  
- ✅ **StudentProfileModel**: محدّث مع Relations
  - Relations: `teacherIds[]`, `groupIds[]`

### 2. UI Updates
- ✅ حذف FloatingAdminButton من Teacher Dashboard
- ✅ إصلاح الأوفرفلو في جميع الصفحات
- ✅ Bottom Navigation جاهز (5 أزرار)

---

## 📋 المطلوب تنفيذه:

### 1. Navigation System
```dart
// في teacher_dashboard_screen.dart
void _onNavTap(int index) {
  switch (index) {
    case 0: // Home (current)
      break;
    case 1: // Groups
      context.push('/teacher-groups', extra: widget.teacherId);
      break;
    case 2: // Students
      context.push('/teacher-students', extra: widget.teacherId);
      break;
    case 3: // Analytics
      context.push('/teacher-analytics', extra: widget.teacherId);
      break;
    case 4: // Settings
      context.push('/teacher-settings', extra: widget.teacherId);
      break;
  }
}
```

### 2. Groups Screen (مع Pagination)
**الصفحة:** `lib/features/groups/presentation/screens/teacher_groups_screen.dart`

**المميزات:**
- عرض المجموعات بـ Pagination (10 groups per page)
- كل كارد يعرض:
  - اسم المجموعة: "3 إعدادي الخميس 4.5 م"
  - الصف: "الصف الثالث الإعدادي"
  - المادة: "رياضيات"
  - عدد الطلاب: "15/30"
  - السعر الشهري: "200 جنيه"
- FAB لإنشاء مجموعة جديدة

**Query مع Pagination:**
```dart
Query query = firestore
    .collection('groups')
    .where('teacherId', isEqualTo: teacherId)
    .where('isActive', isEqualTo: true)
    .orderBy('createdAt', descending: true)
    .limit(10);

// للصفحة التالية:
if (lastDocument != null) {
  query = query.startAfterDocument(lastDocument);
}
```

### 3. Students Screen (مع Pagination)
**الصفحة:** `lib/features/students/presentation/screens/teacher_students_screen.dart`

**Query للطلاب:**
```dart
// الطلاب اللي المدرس موجود في teacherIds بتاعهم
Query query = firestore
    .collection('students')
    .where('teacherIds', arrayContains: teacherId)
    .where('isActive', isEqualTo: true)
    .orderBy('name')
    .limit(20);
```

### 4. Settings Screen
**الصفحة:** `lib/features/settings/presentation/screens/teacher_settings_screen.dart`

**الأقسام:**
1. **إنشاء مجموعة جديدة** → يفتح Dialog
2. **إضافة طالب يدوياً** → يفتح Dialog
3. **استيراد طلاب من Excel** → File Picker
4. **تصدير تقرير الحضور الشهري** → Excel Export
5. **تصدير بيانات الطلاب + QR Codes** → Excel + Images

### 5. Firebase Collections Structure

#### **groups** Collection:
```json
{
  "id": "auto-generated",
  "name": "3 إعدادي الخميس 4.5 م",
  "teacherId": "teacher_uid",
  "grade": "الصف الثالث الإعدادي",
  "subject": "رياضيات",
  "dayOfWeek": "الخميس",
  "time": "4:30 م",
  "studentIds": ["student1_id", "student2_id"],
  "maxStudents": 30,
  "pricePerMonth": 200.0,
  "isActive": true,
  "createdAt": "timestamp",
  "updatedAt": "timestamp",
  "totalStudents": 15,
  "totalSessions": 20,
  "attendanceRate": 85.5
}
```

#### **students** Collection (محدّث):
```json
{
  "id": "auto-generated",
  "userId": "user_uid",
  "name": "أحمد محمد",
  "studentCode": "STD001",
  "teacherIds": ["teacher1_uid", "teacher2_uid"],
  "groupIds": ["group1_id", "group2_id"],
  "grade": "الصف الثالث الإعدادي",
  "parentPhoneNumber": "+201234567890",
  "isActive": true,
  "stats": {
    "totalTeachers": 2,
    "totalGroups": 2,
    "attendanceRate": 90.0
  }
}
```

### 6. Excel Integration

**Dependencies to add in `pubspec.yaml`:**
```yaml
dependencies:
  excel: ^4.0.0
  file_picker: ^6.1.1
  path_provider: ^2.1.1
  qr_flutter: ^4.1.0
```

**استيراد من Excel:**
```dart
// lib/features/students/utils/excel_importer.dart
Future<List<StudentData>> importStudentsFromExcel(String filePath) async {
  var bytes = File(filePath).readAsBytesSync();
  var excel = Excel.decodeBytes(bytes);
  
  List<StudentData> students = [];
  for (var table in excel.tables.keys) {
    for (var row in excel.tables[table]!.rows.skip(1)) { // Skip header
      students.add(StudentData(
        name: row[0]?.value.toString() ?? '',
        grade: row[1]?.value.toString() ?? '',
        phoneNumber: row[2]?.value.toString() ?? '',
      ));
    }
  }
  return students;
}
```

**تصدير إلى Excel:**
```dart
// lib/features/reports/utils/excel_exporter.dart
Future<void> exportAttendanceReport(String teacherId, DateTime month) async {
  var excel = Excel.createExcel();
  Sheet sheet = excel['Sheet1'];
  
  // Headers
  sheet.appendRow(['التاريخ', 'اسم الطالب', 'الحضور']);
  
  // Data from Firestore
  // ... fetch attendance data ...
  
  // Save
  var bytes = excel.encode();
  await File('attendance_${month.month}_${month.year}.xlsx').writeAsBytes(bytes!);
}
```

---

## 🔑 Key Points:

### Firestore Indexes Required:
```
Collection: groups
- teacherId (Ascending), isActive (Ascending), createdAt (Descending)

Collection: students  
- teacherIds (Array), isActive (Ascending), name (Ascending)
```

### Pagination Implementation:
```dart
class GroupsCubit extends Cubit<GroupsState> {
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  
  Future<void> loadMore() async {
    if (!_hasMore) return;
    
    Query query = firestore
        .collection('groups')
        .where('teacherId', isEqualTo: teacherId)
        .limit(10);
        
    if (_lastDocument != null) {
      query = query.startAfterDocument(_lastDocument);
    }
    
    final snapshot = await query.get();
    _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
    _hasMore = snapshot.docs.length == 10;
  }
}
```

---

## 📂 File Structure:
```
lib/
├── features/
│   ├── groups/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   └── group_model.dart ✅
│   │   │   ├── datasources/
│   │   │   │   └── groups_remote_datasource.dart
│   │   │   └── repositories/
│   │   │       └── groups_repository.dart
│   │   └── presentation/
│   │       ├── cubit/
│   │       │   ├── groups_cubit.dart
│   │       │   └── groups_state.dart
│   │       ├── screens/
│   │       │   ├── teacher_groups_screen.dart
│   │       │   └── group_details_screen.dart
│   │       └── widgets/
│   │           └── group_card.dart
│   │
│   ├── students/
│   │   └── [similar structure]
│   │
│   └── settings/
│       └── [similar structure]
```

---

## ⚡ Next Steps:
1. إنشاء Groups Screen مع Pagination
2. إنشاء Students Screen مع Pagination  
3. إنشاء Settings Screen مع Excel Integration
4. ربط Navigation في Teacher Dashboard
5. إضافة Firestore Indexes
6. Testing كامل للـ Relations

