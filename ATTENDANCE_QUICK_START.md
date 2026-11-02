# Attendance Module - Quick Start Guide

## 🚀 Getting Started

The Attendance Module is ready to use! Follow these simple steps to start tracking attendance.

---

## 📋 Prerequisites

✅ All dependencies installed  
✅ Isar database initialized  
✅ Firebase Firestore configured  
✅ DI container setup complete  
✅ Routes registered  

---

## 🎯 How to Use

### Step 1: Navigate to Attendance Sessions

From your teacher dashboard or anywhere in the app:

```dart
Navigator.pushNamed(
  context,
  '/attendance-sessions',
  arguments: teacherId, // Pass current teacher ID
);
```

Or using GoRouter:

```dart
context.pushNamed(
  'attendanceSessions',
  extra: teacherId,
);
```

### Step 2: Create a New Session

1. Tap the **"New Session"** floating action button
2. Fill in the form:
   - **Group ID**: Enter the group identifier
   - **Group Name**: Enter the group display name (e.g., "Grade 10 - Section A")
   - **Subject**: Enter the subject (e.g., "Mathematics")
   - **Total Students**: Enter expected number of students
3. Tap **"Create Session"**

The session is created **instantly** (saved locally) and syncs to Firestore automatically when online.

### Step 3: Mark Attendance

1. Tap on a session card to open it
2. You'll see the **Active Session** screen with:
   - Session information header
   - Live statistics (Present/Absent/Late/Excused)
   - Student list (if you've added students)

#### Option A: Manual Marking
- For each student, tap one of the four status buttons:
  - ✅ **Green** = Present
  - ❌ **Red** = Absent
  - ⏰ **Orange** = Late
  - ℹ️ **Blue** = Excused

#### Option B: QR Code Scanning
1. Tap the **QR scanner icon** in the app bar
2. Scan a student's QR code
3. Student is automatically marked as **Present**

### Step 4: Complete the Session

1. When done marking attendance, tap **"Complete"** button
2. Confirm the action
3. Session status changes to **Completed**

---

## 🔄 Offline Usage

### Working Offline

The Attendance Module works **100% offline**:

1. **No Internet?** No problem!
   - Create sessions
   - Mark attendance
   - Update records
   - Everything saves locally

2. **See Unsynced Count**
   - Check the cloud icon in the app bar
   - Red badge shows unsynced items count

3. **Auto-Sync**
   - When internet returns, sync happens automatically
   - Progress indicator shows sync status
   - Green checkmark when all synced

### Manual Sync

If you want to sync manually:
1. Tap the **cloud icon** in the app bar
2. Sync progress appears
3. Success message shows when complete

---

## 📊 View Statistics

### Student Stats

```dart
final cubit = getIt<AttendanceCubit>();

cubit.loadStudentStats(
  teacherId: 'teacher_123',
  studentId: 'student_456',
  startDate: DateTime(2024, 1, 1), // Optional
  endDate: DateTime(2024, 12, 31), // Optional
);
```

Listen to state:
```dart
BlocBuilder<AttendanceCubit, AttendanceState>(
  builder: (context, state) {
    if (state is StatisticsLoaded) {
      print('Total Sessions: ${state.statistics['totalSessions']}');
      print('Present: ${state.statistics['presentCount']}');
      print('Absent: ${state.statistics['absentCount']}');
      print('Attendance Rate: ${state.statistics['attendanceRate']}%');
    }
    return YourWidget();
  },
)
```

### Group Stats

```dart
cubit.loadGroupStats(
  groupId: 'group_123',
  startDate: DateTime(2024, 1, 1), // Optional
  endDate: DateTime(2024, 12, 31), // Optional
);
```

---

## 🎨 Customization

### Modify Status Colors

Edit `lib/features/attendance/presentation/widgets/attendance_status_button.dart`:

```dart
Color _getColor(AttendanceStatus status) {
  switch (status) {
    case AttendanceStatus.present:
      return Colors.green; // Change to your color
    case AttendanceStatus.absent:
      return Colors.red;
    case AttendanceStatus.late:
      return Colors.orange;
    case AttendanceStatus.excused:
      return Colors.blue;
  }
}
```

### Add Custom Notes

When marking attendance:

```dart
cubit.markAttendance(
  sessionId: 'session_123',
  teacherId: 'teacher_456',
  studentId: 'student_789',
  studentName: 'Ahmed Ali',
  studentCode: '123456',
  groupId: 'group_999',
  status: AttendanceStatus.late,
  markedBy: 'manual',
  notes: 'Arrived 15 minutes late', // Custom note
);
```

---

## 🔧 Integration Points

### Add to Teacher Dashboard

In your teacher dashboard, add a button or card:

```dart
Card(
  child: ListTile(
    leading: Icon(Icons.fact_check, color: Colors.blue),
    title: Text('Attendance'),
    subtitle: Text('Mark and track student attendance'),
    trailing: Icon(Icons.arrow_forward_ios),
    onTap: () {
      context.pushNamed(
        'attendanceSessions',
        extra: teacherId,
      );
    },
  ),
)
```

### Link from Groups

In group detail screen:

```dart
ElevatedButton.icon(
  onPressed: () {
    // Filter sessions by group
    context.pushNamed(
      'attendanceSessions',
      extra: teacherId,
    );
    // Then apply group filter
  },
  icon: Icon(Icons.check_circle),
  label: Text('Take Attendance'),
)
```

---

## 🧪 Testing

### Test Offline Functionality

1. Turn off WiFi/Mobile data
2. Create a session → Should work
3. Mark attendance → Should work
4. Check sync badge → Should show count
5. Turn on internet
6. Watch auto-sync → Should sync automatically
7. Check Firestore → Data should be there

### Test Conflict Resolution

1. **Device A (Offline)**: Mark Student X as Present
2. **Device B (Online)**: Mark Student X as Absent
3. **Device A (Online)**: Connect to internet
4. **Result**: Latest timestamp wins (Device A overwrites Device B if A's change is newer)

---

## 📱 Screen Flow

```
Teacher Dashboard
      ↓
Attendance Sessions Screen
      ↓
   (Tap "New Session")
      ↓
Create Session Dialog
      ↓
   (Fill form & submit)
      ↓
Session Created → Active Session Screen
      ↓
   (Mark attendance)
      ↓
Student Attendance Items
      ↓
   (Tap status buttons OR scan QR)
      ↓
Attendance Marked
      ↓
   (Tap "Complete")
      ↓
Session Completed → Back to Sessions List
```

---

## ⚡ Performance Tips

### Fast Marking
- Use QR scanner for large groups (< 1 second per student)
- Manual marking is instant (no network delay)
- UI updates immediately

### Optimize Sync
- Sync during breaks (not during active marking)
- Let auto-sync handle it naturally
- Manual sync only when needed

### Battery Saving
- Complete sessions when done (reduces background processing)
- Turn off torch in QR scanner when not needed
- Auto-sync is efficient (only syncs changed data)

---

## 🐛 Troubleshooting

### Session Not Showing

**Problem**: Created session but not appearing in list

**Solution**:
1. Pull down to refresh
2. Check if filtering by wrong group
3. Verify teacherId is correct

### Attendance Not Saving

**Problem**: Marked attendance but not persisting

**Solution**:
1. Check Isar database initialization
2. Verify DI container setup
3. Check cubit instantiation
4. Review error logs

### Sync Failing

**Problem**: Unsynced badge stays red even with internet

**Solution**:
1. Check Firestore permissions
2. Verify internet connection (test with browser)
3. Check Firebase console for errors
4. Manual sync to see error message
5. Review sync service logs

### QR Scanner Not Working

**Problem**: Camera not opening or QR not detected

**Solution**:
1. Check camera permissions in AndroidManifest.xml / Info.plist
2. Test with a valid QR code
3. Ensure good lighting
4. Try switching cameras

---

## 📚 API Reference

### AttendanceCubit Methods

```dart
// Session Management
createSession({teacherId, groupId, groupName, subject, totalStudents})
loadActiveSession(sessionId)
loadSessions({teacherId, groupId?, startDate?, endDate?})
completeSession(sessionId)
deleteSession(sessionId)

// Attendance Marking
markAttendance({sessionId, teacherId, studentId, studentName, studentCode, groupId, status, markedBy?, notes?})
markAttendanceByQR({sessionId, teacherId, qrData, groupId})
updateAttendanceStatus({recordId, sessionId, newStatus, notes?})

// Statistics
loadStudentStats({teacherId, studentId, startDate?, endDate?})
loadGroupStats({groupId, startDate?, endDate?})

// Sync
syncAttendance()
checkUnsyncedCount()

// Helpers
startQRScanning()
refresh()
```

### Attendance Status Enum

```dart
enum AttendanceStatus {
  present,  // Student is present
  absent,   // Student is absent
  late,     // Student arrived late
  excused,  // Student has valid excuse
}
```

### Session Status Enum

```dart
enum SessionStatus {
  active,     // Session in progress
  completed,  // Session finished
  cancelled,  // Session cancelled
}
```

---

## 🎉 You're All Set!

The Attendance Module is ready to use. Start by navigating to `/attendance-sessions` and create your first session!

For detailed documentation, see **ATTENDANCE_MODULE_COMPLETE.md**.

**Happy Teaching! 🎓**
