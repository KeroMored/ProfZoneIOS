# نظام الحضور - مخطط التدفق البصري

## 🔄 Complete User Journey

```
┌─────────────────────────────────────────────────────────────────────┐
│                      ATTENDANCE SYSTEM FLOW                          │
└─────────────────────────────────────────────────────────────────────┘

START: Teacher Dashboard → Groups → Select Group → Group Detail Screen
│
│
├─── TAB 1: Students Tab ────────────────────────────────────────────┐
│    │                                                                 │
│    ├─ View students from teacher_student_links                      │
│    ├─ Search students                                               │
│    ├─ FAB: "إضافة طلاب" → Add Students Dialog                       │
│    │   ├─ Add single student                                        │
│    │   ├─ Import from Excel                                         │
│    │   └─ Transfer from another group (QR)                          │
│    └─ Click student → Student Detail Screen (QR code)               │
│                                                                      │
└──────────────────────────────────────────────────────────────────────┘


├─── TAB 2: Sessions Tab ────────────────────────────────────────────┐
│    │                                                                 │
│    ├─ View synced sessions from attendance_sessions                 │
│    │  (Firestore: WHERE groupId + isSynced = true)                  │
│    │                                                                 │
│    ├─ Session Cards show:                                           │
│    │  ├─ Date & Time                                                │
│    │  ├─ Present count (X/Y)                                        │
│    │  └─ Attendance rate (color-coded)                              │
│    │                                                                 │
│    ├─ Click session → AttendanceListScreen                          │
│    │                                                                 │
│    └─ FAB: "حصة جديدة" → OfflineAttendanceScannerScreen             │
│       │                                                              │
│       │                                                              │
│       ▼                                                              │
│    ┌──────────────────────────────────────────────────────────┐    │
│    │  CHECK FOR ACTIVE SESSION                                 │    │
│    │  (SQLite: WHERE groupId + isActive = true)               │    │
│    └──────────────────────────────────────────────────────────┘    │
│       │                                                              │
│       ├─ FOUND ACTIVE SESSION ─────────────────────────────┐        │
│       │  │                                                   │        │
│       │  ▼                                                   │        │
│       │  ┌─────────────────────────────────────────────┐    │        │
│       │  │  RESUME DIALOG                               │    │        │
│       │  ├─────────────────────────────────────────────┤    │        │
│       │  │  حصة مفتوحة                                 │    │        │
│       │  │  Date: 2024-01-15 10:30                     │    │        │
│       │  │  تم تسجيل: 15 طالب                         │    │        │
│       │  │                                             │    │        │
│       │  │  [ إغلاق وبدء جديد ] [ استكمال ]           │    │        │
│       │  └─────────────────────────────────────────────┘    │        │
│       │       │                     │                        │        │
│       │       │                     └──────────────┐         │        │
│       │       ▼                                    ▼         │        │
│       │  CLOSE OLD SESSION                   RESUME SESSION │        │
│       │  (isActive = false)                  (use sessionId)│        │
│       │       │                                    │         │        │
│       │       └────────┬───────────────────────────┘         │        │
│       │                ▼                                     │        │
│       └─ NO ACTIVE SESSION ────────────────────────┘         │        │
│                        │                                     │        │
│                        ▼                                     │        │
│              CREATE NEW SESSION                             │        │
│              (sessionId = timestamp)                        │        │
│              INSERT INTO attendance_sessions                │        │
│              (isActive = true)                              │        │
│                        │                                     │        │
│                        ▼                                     │        │
│    ┌──────────────────────────────────────────────────────┐ │        │
│    │  OFFLINE ATTENDANCE SCANNER SCREEN                    │ │        │
│    ├──────────────────────────────────────────────────────┤ │        │
│    │  ┌───────────────────────────────────────────────┐   │ │        │
│    │  │  Counter: "تم تحضير 15 طالب محلياً"          │   │ │        │
│    │  └───────────────────────────────────────────────┘   │ │        │
│    │                                                       │ │        │
│    │  ┌───────────────────────────────────────────────┐   │ │        │
│    │  │  QR SCANNER AREA                              │   │ │        │
│    │  │  (Mobile Scanner with green overlay)          │   │ │        │
│    │  └───────────────────────────────────────────────┘   │ │        │
│    │                                                       │ │        │
│    │  ┌───────────────────────────────────────────────┐   │ │        │
│    │  │  آخر الحاضرين:                                │   │ │        │
│    │  │  ✓ أحمد محمد - 10:35                         │   │ │        │
│    │  │  ✓ سارة أحمد - 10:34                         │   │ │        │
│    │  │  ✓ محمد علي - 10:33                          │   │ │        │
│    │  └───────────────────────────────────────────────┘   │ │        │
│    │                                                       │ │        │
│    │  ┌───────────────────────────────────────────────┐   │ │        │
│    │  │  [ عرض الحضور الكامل ]                        │   │ │        │
│    │  │  [ مزامنة الآن ]                              │   │ │        │
│    │  └───────────────────────────────────────────────┘   │ │        │
│    └──────────────────────────────────────────────────────┘ │        │
│                        │                                     │        │
│                        ▼                                     │        │
│              QR CODE SCANNED                                │        │
│              Parse: studentId|name|code                     │        │
│                        │                                     │        │
│                        ▼                                     │        │
│         ┌──────────────────────────────────┐                │        │
│         │  Check Duplicate                 │                │        │
│         │  isStudentScanned(sessionId,     │                │        │
│         │                   studentId)     │                │        │
│         └──────────────────────────────────┘                │        │
│                │                │                            │        │
│         ALREADY SCANNED    NEW SCAN                         │        │
│                │                │                            │        │
│                ▼                ▼                            │        │
│         ⚠️ Warning        ✅ Success                         │        │
│         "تم التسجيل       INSERT record                     │        │
│          مسبقاً"          UPDATE count                      │        │
│                           Haptic feedback                   │        │
│                           Show message                      │        │
│                                │                            │        │
│                                ▼                            │        │
│                        REFRESH UI                           │        │
│                        (counter + list)                     │        │
│                                                             │        │
└──────────────────────────────────────────────────────────────┘

                                │
                                ▼
                    USER CLICKS "مزامنة الآن"
                                │
                                ▼
                    ┌──────────────────────────┐
                    │  SYNC TO FIRESTORE       │
                    ├──────────────────────────┤
                    │  1. Read session         │
                    │  2. Read all records     │
                    │  3. Batch write:         │
                    │     - attendance_sessions│
                    │     - attendance_records │
                    │  4. Update SQLite:       │
                    │     - is_synced = true   │
                    │     - synced_at = now    │
                    │     - is_active = false  │
                    └──────────────────────────┘
                                │
                    ┌───────────┴───────────┐
                    ▼                       ▼
              ✅ SUCCESS               ❌ ERROR
              "تم المزامنة            "فشل المزامنة"
               بنجاح"                 (data stays in SQLite)
                    │                       │
                    ▼                       ▼
              SESSION APPEARS         CAN RETRY LATER
              IN SESSIONS TAB

```

---

## 🗂️ Data Storage Layers

```
┌─────────────────────────────────────────────────────────────────┐
│                        DATA FLOW                                 │
└─────────────────────────────────────────────────────────────────┘

                    ┌──────────────────┐
                    │   PRESENTATION   │
                    │   (Flutter UI)   │
                    └────────┬─────────┘
                             │
                             ▼
                    ┌──────────────────┐
                    │  DATA SOURCE     │
                    │  (Repository)    │
                    └─────┬──────┬─────┘
                          │      │
                    LOCAL │      │ REMOTE
                          ▼      ▼
              ┌───────────────┐ ┌─────────────┐
              │    SQLITE     │ │  FIRESTORE  │
              │   (Offline)   │ │  (Online)   │
              ├───────────────┤ ├─────────────┤
              │ - Sessions    │ │ - Sessions  │
              │ - Records     │ │ - Records   │
              │ - is_active   │ │             │
              │ - is_synced   │ │             │
              └───────────────┘ └─────────────┘
                     │                  │
                     └────────┬─────────┘
                              │
                         Manual Sync
                         (User Action)
```

---

## 📊 Database Schema Relations

```
┌────────────────────────────────────────────────────────────────┐
│                    ENTITY RELATIONSHIPS                         │
└────────────────────────────────────────────────────────────────┘

     ┌──────────┐         ┌──────────────────┐         ┌──────────┐
     │ TEACHERS │────1:N──│ ATTENDANCE       │──N:1────│  GROUPS  │
     └──────────┘         │ SESSIONS         │         └──────────┘
          │               └────────┬─────────┘
          │                        │
          │                       1:N
          │                        │
          │               ┌────────▼─────────┐
          │               │ ATTENDANCE       │
          └────────1:N────│ RECORDS          │
                          └────────┬─────────┘
                                   │
                                  N:1
                                   │
                          ┌────────▼─────────┐
                          │   STUDENTS       │
                          └──────────────────┘

SQLite Tables:
- attendance_sessions (sessionId PK)
- attendance_records (recordId PK, sessionId FK)

Firestore Collections:
- attendance_sessions/{sessionId}
- attendance_records/{recordId}
- groups/{groupId}
- students/{studentId}
- teacher_student_links/{linkId}
```

---

## 🎭 State Machine - Session Lifecycle

```
                    ┌─────────────┐
                    │   CREATED   │
                    │ isActive=T  │
                    │ isSynced=F  │
                    └──────┬──────┘
                           │
                           │ Scan students
                           ▼
                    ┌─────────────┐
                    │   ACTIVE    │
                    │ isActive=T  │
                    │ isSynced=F  │
                    │ count > 0   │
                    └──────┬──────┘
                           │
                 ┌─────────┴─────────┐
                 │                   │
          User closes app      User clicks sync
                 │                   │
                 ▼                   ▼
          ┌─────────────┐     ┌─────────────┐
          │   PAUSED    │     │   SYNCING   │
          │ isActive=T  │     │ isActive=T  │
          │ isSynced=F  │     │ isSynced=F  │
          └──────┬──────┘     └──────┬──────┘
                 │                   │
          Resume dialog          Success
                 │                   │
                 ▼                   ▼
          ┌─────────────┐     ┌─────────────┐
          │  RESUMED    │     │   SYNCED    │
          │ isActive=T  │     │ isActive=F  │
          │ isSynced=F  │     │ isSynced=T  │
          └─────────────┘     │ syncedAt=now│
                              └─────────────┘
                                     │
                              Appears in
                              Sessions Tab
```

---

## 🔐 Security & Performance

### Firestore Security Rules (Recommended)
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Attendance Sessions
    match /attendance_sessions/{sessionId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null 
                    && request.auth.uid == request.resource.data.teacherId;
      allow update: if request.auth != null 
                    && request.auth.uid == resource.data.teacherId;
      allow delete: if false; // No deletes allowed
    }
    
    // Attendance Records
    match /attendance_records/{recordId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null;
      allow delete: if false; // No deletes allowed
    }
  }
}
```

### Firestore Indexes (Required)
```
Collection: attendance_sessions
- groupId (Ascending) + isSynced (Ascending) + sessionDate (Descending)
- teacherId (Ascending) + sessionDate (Descending)
- groupId (Ascending) + isActive (Ascending)

Collection: attendance_records
- sessionId (Ascending) + scannedAt (Descending)
- studentId (Ascending) + scannedAt (Descending)
- sessionId (Ascending) + isSynced (Ascending)
```

### SQLite Indexes (Already Created)
```sql
-- Sessions
CREATE INDEX idx_sessions_group_id ON attendance_sessions(group_id);
CREATE INDEX idx_sessions_teacher_id ON attendance_sessions(teacher_id);
CREATE INDEX idx_sessions_is_active ON attendance_sessions(is_active);
CREATE INDEX idx_sessions_is_synced ON attendance_sessions(is_synced);

-- Records
CREATE INDEX idx_records_session_id ON attendance_records(session_id);
CREATE INDEX idx_records_student_id ON attendance_records(student_id);
CREATE INDEX idx_records_is_synced ON attendance_records(is_synced);
```

---

## 🎯 Key Features Visualization

### Feature 1: 100% Offline First
```
User Action → SQLite → UI Update
                ↓
         (stays in SQLite)
                ↓
      Manual Sync Button
                ↓
            Firestore
```

### Feature 2: No Data Loss
```
App Crash → SQLite Intact → Resume on Restart
Network Fail → SQLite Intact → Retry Sync Later
Device Off → SQLite Intact → Resume on Power On
```

### Feature 3: Manual Sync Only
```
✅ User Control: "مزامنة الآن"
❌ No Auto-Sync
❌ No Background Sync
✅ Explicit User Action Required
```

### Feature 4: Session Resume
```
Session Active → App Close → SQLite (isActive=true)
                                    ↓
                           App Reopen
                                    ↓
                           Check Active
                                    ↓
                         Resume Dialog
                              ↙     ↘
                     Resume        Close & New
```

---

**This visual diagram complements the technical documentation.**
**Use it for quick reference and onboarding.**

🎨 Created: 2026-07-24
📊 Status: Complete & Production Ready
