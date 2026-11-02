# نظام الحضور - Architecture الكامل

## 🎯 الأهداف
1. **100% Offline-First**: يعمل بدون إنترنت تماماً
2. **Data Persistence**: البيانات لا تضيع أبداً
3. **Manual Sync Only**: المزامنة يدوية فقط
4. **Session Resume**: استكمال الحصة بعد إغلاق التطبيق
5. **Production-Ready**: بدون أخطاء

---

## 📊 Data Model

### 1. Local Database (SQLite - Drift)

#### attendance_sessions Table
```sql
CREATE TABLE attendance_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT UNIQUE NOT NULL,
  group_id TEXT NOT NULL,
  group_name TEXT NOT NULL,
  teacher_id TEXT NOT NULL,
  session_date INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  is_synced BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,  -- NEW: للحصص المفتوحة
  synced_at INTEGER,
  total_students INTEGER DEFAULT 0,
  present_count INTEGER DEFAULT 0
);
```

#### attendance_records Table
```sql
CREATE TABLE attendance_records (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  record_id TEXT UNIQUE NOT NULL,
  session_id TEXT NOT NULL,
  student_id TEXT NOT NULL,
  student_name TEXT NOT NULL,
  student_code TEXT NOT NULL,
  scanned_at INTEGER NOT NULL,
  is_synced BOOLEAN DEFAULT FALSE,
  synced_at INTEGER,
  FOREIGN KEY (session_id) REFERENCES attendance_sessions(session_id)
);
```

### 2. Remote Database (Firestore)

#### attendance_sessions Collection
```
{
  sessionId: string,
  groupId: string,
  groupName: string,
  teacherId: string,
  sessionDate: timestamp,
  createdAt: timestamp,
  isSynced: boolean,
  totalStudents: number,
  presentCount: number,
  absentCount: number,
  lateCount: number,
  attendanceRate: number
}
```

#### attendance_records Collection
```
{
  recordId: string,
  sessionId: string,
  studentId: string,
  studentName: string,
  studentCode: string,
  scannedAt: timestamp,
  status: 'present' | 'absent' | 'late' | 'excused'
}
```

---

## 🔄 User Flow

### Flow 1: بدء حصة جديدة
```
1. المستخدم يضغط "حصة جديدة" من GroupDetailScreen
2. System checks: هل يوجد حصة نشطة (is_active = true) لهذه المجموعة؟
   - نعم → Resume الحصة القديمة
   - لا → Create حصة جديدة
3. Open QR Scanner Screen
4. عرض: "تم تحضير X طالب محلياً"
```

### Flow 2: مسح QR Code
```
1. QR Code scanned
2. Parse: studentId|studentName|studentCode
3. Check SQLite: isStudentScanned(sessionId, studentId)
   - Yes → رسالة "تم التسجيل مسبقاً"
   - No → INSERT into attendance_records
4. UPDATE attendance_sessions SET present_count++
5. Refresh UI (counter + recent list)
6. Haptic feedback + Success message
```

### Flow 3: إغلاق التطبيق
```
1. User closes app
2. Session بقى is_active = true في SQLite
3. البيانات محفوظة 100%
```

### Flow 4: فتح التطبيق مرة أخرى
```
1. App opens
2. Check: أي حصص نشطة (is_active = true)?
3. Show dialog: "لديك حصة مفتوحة - استكمال؟"
   - نعم → Resume session
   - لا → Close session (is_active = false)
```

### Flow 5: المزامنة اليدوية
```
1. User clicks "مزامنة الآن"
2. Read session + all records من SQLite
3. Upload to Firestore (batch write)
4. On success:
   - Mark is_synced = true in SQLite
   - Mark is_active = false
   - Show success message
5. On error:
   - Keep data in SQLite
   - Show error message
   - User can retry later
```

---

## 🔐 Data Integrity Rules

### Rule 1: No Data Loss
- كل scan يُحفظ فوراً في SQLite
- Transaction-based writes
- Error handling مع rollback

### Rule 2: Duplicate Prevention
- UNIQUE constraint على (session_id, student_id)
- Check قبل الحفظ
- رسالة واضحة للمستخدم

### Rule 3: Session Management
- حصة واحدة نشطة لكل group في نفس الوقت
- Auto-close بعد 24 ساعة من آخر scan
- Manual close متاح

### Rule 4: Sync Integrity
- All or nothing (transaction)
- Retry mechanism
- Conflict resolution (last write wins)

---

## 🎨 UI States

### Scanner Screen States
1. **Active Scanning**
   - QR Scanner working
   - Counter visible
   - Recent list visible
   - Sync button enabled if count > 0

2. **Processing**
   - Scanner paused
   - Loading indicator
   - Prevent duplicate scans

3. **Success Feedback**
   - Green flash
   - Haptic feedback
   - Name displayed
   - Counter updated

4. **Error Feedback**
   - Red flash
   - Error message
   - Scanner resumed

### Session List States
1. **Loading**: Shimmer cards
2. **Empty**: "لا توجد حصص"
3. **Data**: List of sessions with:
   - Date & Time
   - Attendance count (X/Y)
   - Attendance rate %
   - Sync status badge

---

## 🔗 Relations

### Group → Sessions (One-to-Many)
```
groups (groupId) ← attendance_sessions (groupId)
```

### Session → Records (One-to-Many)
```
attendance_sessions (sessionId) ← attendance_records (sessionId)
```

### Student → Records (One-to-Many)
```
students (studentId) ← attendance_records (studentId)
```

### Teacher → Sessions (One-to-Many)
```
teachers (teacherId) ← attendance_sessions (teacherId)
```

---

## 📱 Screens Structure

### 1. GroupDetailScreen (with Tabs)
```
├── Tab 1: Students
│   ├── StreamBuilder (teacher_student_links)
│   └── FAB: "إضافة طلاب"
│
└── Tab 2: Sessions
    ├── StreamBuilder (attendance_sessions WHERE groupId + isSynced)
    ├── Session Cards
    └── FAB: "حصة جديدة"
```

### 2. OfflineAttendanceScannerScreen
```
├── AppBar (Group name + Date)
├── QR Scanner
├── Overlay + Scan area
├── Counter badge
├── Recent attendances list
└── Bottom sheet:
    ├── "عرض الحضور الكامل"
    └── "مزامنة الآن"
```

### 3. AttendanceListScreen
```
├── AppBar (Session date)
├── Stats card (X/Y - Rate%)
├── StreamBuilder from SQLite
├── Student list with:
│   ├── Name
│   ├── Code
│   └── Scan time
└── Export button (optional)
```

---

## ⚡ Performance Optimizations

### 1. SQLite Indexing
```sql
CREATE INDEX idx_session_id ON attendance_records(session_id);
CREATE INDEX idx_student_id ON attendance_records(student_id);
CREATE INDEX idx_is_synced ON attendance_sessions(is_synced);
CREATE INDEX idx_is_active ON attendance_sessions(is_active);
```

### 2. Batch Operations
- Sync 50 records at a time
- Progress indicator
- Pause/Resume capability

### 3. Query Optimization
- Limit results (pagination)
- Select only needed fields
- Use compiled statements

---

## 🐛 Error Scenarios & Handling

### Scenario 1: Network Failure During Sync
```
Action: Keep data in SQLite
UI: "فشل المزامنة - البيانات محفوظة محلياً"
Retry: Manual button available
```

### Scenario 2: App Crash During Scan
```
Action: SQLite transaction ensures atomicity
Result: Either saved completely or not at all
Recovery: Auto-resume on app restart
```

### Scenario 3: QR Code Invalid Format
```
Action: Show error message
UI: "رمز QR غير صحيح"
Recovery: Continue scanning
```

### Scenario 4: Duplicate Scan
```
Action: Check before insert
UI: "تم تسجيل حضور الطالب مسبقاً"
Recovery: Continue scanning
```

### Scenario 5: Storage Full
```
Action: Try to free space (delete old synced data)
UI: "المساحة ممتلئة - جرب المزامنة"
Recovery: Sync to free up space
```

---

## 🎬 Implementation Priority

### Phase 1: Core Functionality (Critical)
1. ✅ SQLite schema with migrations
2. ✅ Session create/resume/close logic
3. ✅ QR scan + save to SQLite
4. ✅ Counter + recent list
5. ✅ Manual sync to Firestore

### Phase 2: UI/UX Polish
1. Active session dialog on app start
2. Better error messages
3. Loading states
4. Success animations

### Phase 3: Advanced Features
1. Export to Excel
2. Bulk sync optimization
3. Background sync (optional)
4. Analytics dashboard

---

## 📝 Code Structure

```
attendance/
├── data/
│   ├── datasources/
│   │   ├── attendance_local_datasource.dart (SQLite)
│   │   └── attendance_remote_datasource.dart (Firestore)
│   ├── models/
│   │   ├── attendance_session_model.dart
│   │   ├── attendance_record_model.dart
│   │   └── attendance_record_local.dart
│   ├── repositories/
│   │   └── attendance_repository_impl.dart
│   └── converters/
│       └── attendance_converters.dart
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
└── presentation/
    ├── cubit/
    │   ├── attendance_cubit.dart
    │   └── attendance_state.dart
    └── screens/
        ├── offline_attendance_scanner_screen.dart
        ├── attendance_list_screen.dart
        └── session_resume_dialog.dart
```

---

## ✅ Testing Checklist

### Unit Tests
- [ ] createSession()
- [ ] recordAttendance()
- [ ] isStudentScanned()
- [ ] getSessionAttendanceCount()
- [ ] syncSession()

### Integration Tests
- [ ] Create → Scan → Close → Resume
- [ ] Scan → Sync → Verify Firestore
- [ ] Duplicate scan prevention
- [ ] Network failure handling

### UI Tests
- [ ] QR scanner opens
- [ ] Counter updates
- [ ] Recent list updates
- [ ] Sync button works
- [ ] Resume dialog appears

---

## 🚀 Ready for Production

### Checklist
- [ ] All TODO comments removed
- [ ] Error handling complete
- [ ] Loading states implemented
- [ ] SQLite migrations tested
- [ ] Firestore security rules set
- [ ] Performance tested (1000+ students)
- [ ] Offline mode tested
- [ ] Data integrity verified
- [ ] UI/UX reviewed
- [ ] Documentation complete

---

هذا هو الـ Architecture الكامل.  
الآن سأبدأ التطبيق خطوة بخطوة.
