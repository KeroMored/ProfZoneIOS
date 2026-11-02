# 🎯 نظام الحضور Offline - التصميم الكامل

## 📊 نظرة عامة

**الهدف:** نظام حضور يعمل بدون نت، يحفظ البيانات محلياً، ويزامن لاحقاً.

---

## 🔄 User Flow

```
1. المدرس يدخل "حصص اليوم"
   ↓
2. يختار المجموعة
   ↓
3. يفتح QR Scanner تلقائياً
   ↓
4. يسكن QR للطلاب (offline)
   ↓
5. كل scan يتحفظ في SQLite
   ↓
6. يضغط "عرض الحضور" → قائمة الطلاب
   ↓
7. يضغط "مزامنة" → رفع للـ Firestore
```

---

## 🗄️ Database Schema (Drift/SQLite)

### 1. AttendanceSessions (الحصص)
```dart
class AttendanceSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId => text()(); // UUID
  TextColumn get groupId => text()();
  TextColumn get groupName => text()();
  TextColumn get teacherId => text()();
  DateTimeColumn get sessionDate => dateTime()();
  TextColumn get sessionTime => text()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
}
```

### 2. AttendanceRecords (سجلات الحضور)
```dart
class AttendanceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get recordId => text()(); // UUID
  TextColumn get sessionId => text()(); // FK to session
  TextColumn get studentId => text()();
  TextColumn get studentName => text()();
  TextColumn get studentCode => text()();
  DateTimeColumn get scannedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
}
```

---

## 📱 الصفحات المطلوبة

### 1. **Today's Sessions Screen** (حصص اليوم)
```
- عرض مجموعات اليوم
- كل مجموعة → Card
- عند الضغط → QR Scanner
```

### 2. **QR Scanner Screen** (سكانر الحضور)
```
├── QR Scanner View (كامل الشاشة)
├── Header:
│   ├── اسم المجموعة
│   ├── التاريخ والوقت
│   └── زرار "✓" (حفظ وخروج)
├── Counter: "تم تحضير X طالب محلياً"
├── الطلاب المحضرين (آخر 5)
└── Bottom Buttons:
    ├── [عرض الحضور الكامل]
    └── [مزامنة الآن] (لو فيه نت)
```

### 3. **Attendance List Screen** (قائمة الحضور)
```
├── Header: "الحضور - [اسم المجموعة]"
├── Stats: "حاضر: X من Y"
├── List (Pagination):
│   ├── Student Item
│   │   ├── الاسم
│   │   ├── الكود
│   │   ├── وقت الحضور
│   │   └── حالة المزامنة (✓ أو ⏱)
└── FAB: "مزامنة الكل"
```

### 4. **Group Sessions History** (تاريخ حصص المجموعة)
```
├── في صفحة المجموعة
├── Tab: "الحصص السابقة"
├── List:
│   ├── Session Card
│   │   ├── التاريخ
│   │   ├── عدد الحاضرين
│   │   ├── حالة المزامنة
│   │   └── زرار "عرض التفاصيل"
└── FAB: "+ حصة جديدة"
```

---

## 🔧 المكونات التقنية

### 1. **Drift Database**
```dart
@DriftDatabase(
  tables: [AttendanceSessions, AttendanceRecords],
  daos: [AttendanceDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  
  @override
  int get schemaVersion => 1;
}
```

### 2. **AttendanceDao**
```dart
@DriftAccessor(tables: [AttendanceSessions, AttendanceRecords])
class AttendanceDao extends DatabaseAccessor<AppDatabase> {
  // CRUD operations
  Future<int> createSession(AttendanceSession session);
  Future<int> addAttendanceRecord(AttendanceRecord record);
  Future<List<AttendanceRecord>> getSessionRecords(String sessionId);
  Future<List<AttendanceSession>> getUnsyncedSessions();
  Future<void> markSessionAsSynced(String sessionId);
}
```

### 3. **Offline First Repository**
```dart
class AttendanceRepository {
  final AttendanceDao dao;
  final FirebaseFirestore firestore;
  
  // Save locally first
  Future<void> recordAttendance(String sessionId, Student student) async {
    await dao.addAttendanceRecord(...);
  }
  
  // Sync to Firestore
  Future<void> syncSession(String sessionId) async {
    final records = await dao.getSessionRecords(sessionId);
    // Upload to Firestore
    // Mark as synced
  }
}
```

---

## 🎨 UI Components

### 1. **SessionCard** (كارت المجموعة)
```dart
SessionCard(
  groupName: "الصف الثالث - الخميس 4:30م",
  attendanceCount: 15, // من SQLite
  isSynced: false,
  onTap: () => openQRScanner(),
  onSync: () => syncSession(),
)
```

### 2. **QRScannerView** (شاشة السكانر)
```dart
QRScannerView(
  onScan: (qrCode) async {
    // Parse student data
    // Save to SQLite immediately
    // Show success animation
    // Update counter
  },
)
```

### 3. **AttendanceRecordItem** (عنصر الحضور)
```dart
AttendanceRecordItem(
  studentName: "أحمد محمد",
  studentCode: "12345",
  scannedAt: DateTime.now(),
  isSynced: true,
)
```

---

## 🔄 Sync Strategy

### متى نزامن؟
1. **يدوي:** لما المدرس يضغط "مزامنة"
2. **تلقائي:** لما يفتح التطبيق ويكون فيه نت
3. **خلفية:** Background sync (اختياري)

### عملية المزامنة:
```dart
Future<void> syncAllPendingSessions() async {
  if (!await networkInfo.isConnected) return;
  
  final unsyncedSessions = await dao.getUnsyncedSessions();
  
  for (final session in unsyncedSessions) {
    try {
      // 1. Upload session to Firestore
      await firestore.collection('attendance_sessions').doc(session.sessionId).set({
        'groupId': session.groupId,
        'teacherId': session.teacherId,
        'date': session.sessionDate,
        'time': session.sessionTime,
      });
      
      // 2. Upload attendance records
      final records = await dao.getSessionRecords(session.sessionId);
      final batch = firestore.batch();
      
      for (final record in records) {
        final docRef = firestore
            .collection('attendance_sessions')
            .doc(session.sessionId)
            .collection('records')
            .doc(record.recordId);
        
        batch.set(docRef, {
          'studentId': record.studentId,
          'studentName': record.studentName,
          'scannedAt': record.scannedAt,
        });
      }
      
      await batch.commit();
      
      // 3. Mark as synced locally
      await dao.markSessionAsSynced(session.sessionId);
      
    } catch (e) {
      // Log error, continue with next session
    }
  }
}
```

---

## 📦 Dependencies المطلوبة

```yaml
dependencies:
  # Already have
  drift: ^2.21.0
  
  # Need to add
  mobile_scanner: ^5.2.3  # QR Scanner
  uuid: ^4.5.1           # Generate IDs
  
dev_dependencies:
  drift_dev: ^2.21.2
  build_runner: ^2.4.13
```

---

## 🚀 Implementation Steps

### Phase 1: Database Setup (30 min)
1. ✅ Create Drift tables
2. ✅ Create DAO
3. ✅ Setup database

### Phase 2: QR Scanner Screen (45 min)
1. ✅ QR Scanner UI
2. ✅ Scan and save to SQLite
3. ✅ Show counter
4. ✅ Success animations

### Phase 3: Attendance List (30 min)
1. ✅ Fetch from SQLite
2. ✅ Display list
3. ✅ Pagination

### Phase 4: Sync System (45 min)
1. ✅ Sync button
2. ✅ Upload to Firestore
3. ✅ Update sync status
4. ✅ Error handling

### Phase 5: Sessions History (30 min)
1. ✅ Display in group detail
2. ✅ FAB for new session
3. ✅ Session details

---

## 🎯 Key Features

### ✅ Offline First
- لا يحتاج نت للعمل
- يحفظ كل شيء محلياً
- سريع جداً

### ✅ Data Persistence
- البيانات محفوظة حتى لو قفل الموبايل
- مافيش فقدان بيانات
- SQLite موثوق 100%

### ✅ Smart Sync
- يزامن بس لما يكون فيه نت
- Batch operations للسرعة
- Error recovery

### ✅ User Friendly
- واجهة بسيطة وواضحة
- Feedback فوري
- مؤشرات الحالة واضحة

---

## 🔐 Security

### Local Storage:
- SQLite encrypted (optional)
- App sandbox protection

### Sync:
- Firebase Authentication
- Teacher ID validation
- Timestamp verification

---

## 📊 Performance

### Expected:
- **Scan speed:** < 1 second
- **Save to SQLite:** < 100ms
- **Load attendance list:** < 200ms
- **Sync 100 records:** < 5 seconds

---

## 🎨 UI/UX Considerations

### QR Scanner:
- Full screen
- Clear target area
- Success vibration/sound
- Student name confirmation

### Counters:
- "تم تحضير 15 طالب محلياً"
- "غير مزامن: 3 حصص"
- Clear visual indicators

### Sync Status:
- ✓ مزامن (أخضر)
- ⏱ في الانتظار (برتقالي)
- ✗ فشل (أحمر - مع retry)

---

تم التصميم بواسطة: Kiro AI Assistant  
التاريخ: 21 يوليو 2026
