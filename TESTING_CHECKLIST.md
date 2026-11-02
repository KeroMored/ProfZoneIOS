# نظام الحضور - Testing Checklist

## ✅ Pre-Testing Setup

### Environment
- [ ] Device: Android/iOS (specify)
- [ ] Flutter version: ___________
- [ ] Build type: Debug / Release
- [ ] Internet: ON / OFF
- [ ] Date & Time: ___________

### Data Preparation
- [ ] Firebase project configured
- [ ] Test teacher account created
- [ ] Test group created with students
- [ ] Student QR codes generated and printed
- [ ] SQLite database cleared (fresh start)

---

## 🧪 Test Cases

### TC-01: Create New Session (Happy Path)
**Prerequisites:** No active session exists

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Open GroupDetailScreen | Shows group info + tabs | | |
| 2 | Click "الحصص" tab | Shows empty sessions or old synced sessions | | |
| 3 | Click FAB "حصة جديدة" | Scanner opens immediately (no dialog) | | |
| 4 | Verify counter | Shows "تم تحضير 0 طالب محلياً" | | |
| 5 | Verify scanner state | Green overlay visible, camera active | | |

**Result:** [ PASS / FAIL ]

---

### TC-02: Scan Students QR Codes
**Prerequisites:** Session is active

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Scan valid student QR | Success message "✓ [name] - تم التسجيل" | | |
| 2 | Check counter | Increments: "تم تحضير 1 طالب محلياً" | | |
| 3 | Check recent list | Student name appears in recent list | | |
| 4 | Check haptic | Device vibrates (if supported) | | |
| 5 | Scan same QR again | Warning "⚠️ [name] تم تسجيل حضوره مسبقاً" | | |
| 6 | Check counter | Stays same (no increment) | | |
| 7 | Scan 5 more students | All appear in recent list (max 5) | | |

**Result:** [ PASS / FAIL ]

---

### TC-03: View Attendance List
**Prerequisites:** 3+ students scanned

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Click "عرض الحضور الكامل" | AttendanceListScreen opens | | |
| 2 | Verify stats header | Shows correct counts (الحاضرين/مزامن/قيد الانتظار) | | |
| 3 | Verify list | All scanned students visible | | |
| 4 | Check student card | Shows name, code, scan time | | |
| 5 | Check sync badge | Shows "في الانتظار" (orange) | | |
| 6 | Pull to refresh | List reloads successfully | | |
| 7 | Go back | Returns to scanner | | |

**Result:** [ PASS / FAIL ]

---

### TC-04: Manual Sync
**Prerequisites:** 3+ students scanned, Internet ON

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Click "مزامنة الآن" | Loading dialog appears | | |
| 2 | Wait for sync | Success message "✓ تم المزامنة بنجاح" | | |
| 3 | Open Firebase Console | Session document exists in attendance_sessions | | |
| 4 | Check Firestore | Record documents exist in attendance_records | | |
| 5 | Check counts | presentCount matches scanned count | | |
| 6 | Back to scanner | Counter still shows local count | | |
| 7 | Open attendance list | Sync badges now show "مزامن" (green) | | |

**Result:** [ PASS / FAIL ]

---

### TC-05: Session Resume (Critical!)
**Prerequisites:** Active session with 2+ students scanned

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Note current count | e.g., "تم تحضير 5 طالب محلياً" | | |
| 2 | Close app completely | Force stop or kill app | | |
| 3 | Reopen app | App launches successfully | | |
| 4 | Navigate to group detail | Shows group normally | | |
| 5 | Click "حصة جديدة" | **Resume dialog appears** | | |
| 6 | Verify dialog content | Shows date, time, student count (5) | | |
| 7 | Click "استكمال" | Scanner opens with same count | | |
| 8 | Verify counter | Shows "تم تحضير 5 طالب محلياً" | | |
| 9 | Scan new student | Count increments to 6 | | |
| 10 | View attendance list | Shows all 6 students | | |

**Result:** [ PASS / FAIL ]

---

### TC-06: Close and Start New Session
**Prerequisites:** Active session exists

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Open scanner (resume dialog) | Dialog appears | | |
| 2 | Click "إغلاق وبدء حصة جديدة" | Scanner opens | | |
| 3 | Verify counter | Shows "تم تحضير 0 طالب محلياً" | | |
| 4 | Verify recent list | Empty | | |
| 5 | Scan students | Works normally | | |

**Result:** [ PASS / FAIL ]

---

### TC-07: Multiple Sessions per Group
**Prerequisites:** None

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Create session 1 | Scan 5 students, sync | | |
| 2 | Create session 2 | Scan 7 students, sync | | |
| 3 | Go to "الحصص" tab | Shows 2 sessions | | |
| 4 | Click session 1 | Shows 5 students | | |
| 5 | Back, click session 2 | Shows 7 students | | |
| 6 | Check Firestore | 2 distinct session documents | | |

**Result:** [ PASS / FAIL ]

---

### TC-08: Invalid QR Code
**Prerequisites:** Session active

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Scan random QR (not student) | Error message or ignored | | |
| 2 | Check counter | No increment | | |
| 3 | Scan valid QR after | Works normally | | |

**Result:** [ PASS / FAIL ]

---

### TC-09: Sync Without Internet
**Prerequisites:** Students scanned, Internet OFF

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Turn OFF internet | Airplane mode or disable WiFi/data | | |
| 2 | Click "مزامنة الآن" | Loading appears | | |
| 3 | Wait for timeout | Error message "❌ فشل المزامنة - سيتم المحاولة لاحقاً" | | |
| 4 | Check attendance list | Students still show "في الانتظار" | | |
| 5 | Turn ON internet | - | | |
| 6 | Click "مزامنة الآن" again | Success this time | | |
| 7 | Check Firestore | Data now synced | | |

**Result:** [ PASS / FAIL ]

---

### TC-10: Large Session (Performance)
**Prerequisites:** 50+ printed QR codes available

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Create session | - | | |
| 2 | Scan 50 students continuously | All scans successful, no lag | | |
| 3 | Check counter | Shows "تم تحضير 50 طالب محلياً" | | |
| 4 | Open attendance list | Loads in < 2 seconds | | |
| 5 | Scroll through list | Smooth scrolling | | |
| 6 | Click "مزامنة الآن" | Sync completes in < 10 seconds | | |
| 7 | Check Firestore | All 50 records present | | |

**Result:** [ PASS / FAIL ]

---

### TC-11: Concurrent Sessions (Different Groups)
**Prerequisites:** 2 groups created

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Open Group A → Create session | Scan 3 students | | |
| 2 | Go back to dashboard | - | | |
| 3 | Open Group B → Create session | Scan 5 students | | |
| 4 | Go back to Group A | Resume dialog appears | | |
| 5 | Resume Group A session | Shows 3 students | | |
| 6 | Add 2 more students | Total = 5 | | |
| 7 | Sync both sessions | Both appear in respective tabs | | |

**Result:** [ PASS / FAIL ]

---

### TC-12: App Behavior - Kill During Scan
**Prerequisites:** Session active, 3+ students scanned

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | While scanning | Note count (e.g., 3) | | |
| 2 | Force kill app | Task manager or system kill | | |
| 3 | Check SQLite (optional) | Data should be intact | | |
| 4 | Reopen app | App starts normally | | |
| 5 | Navigate to scanner | Resume dialog appears | | |
| 6 | Check count in dialog | Shows 3 students | | |
| 7 | Resume | Continue normally | | |

**Result:** [ PASS / FAIL ]

---

### TC-13: Sessions Tab - Empty State
**Prerequisites:** New group with no sessions

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Create new group | - | | |
| 2 | Open group detail | - | | |
| 3 | Click "الحصص" tab | Shows empty state | | |
| 4 | Verify message | "لا توجد حصص متزامنة" | | |
| 5 | Verify icon | Event icon (grey) | | |

**Result:** [ PASS / FAIL ]

---

### TC-14: Session Card Data Accuracy
**Prerequisites:** Synced session with known data

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Create session | Scan 8 out of 10 students | | |
| 2 | Sync session | - | | |
| 3 | Go to "الحصص" tab | Session card visible | | |
| 4 | Verify date | Shows correct date | | |
| 5 | Verify time | Shows correct time | | |
| 6 | Verify count | Shows "8 / 10" (if total known) | | |
| 7 | Verify percentage | Shows 80% (green) | | |
| 8 | Click card | Opens AttendanceListScreen | | |
| 9 | Verify students | Shows all 8 students | | |

**Result:** [ PASS / FAIL ]

---

### TC-15: Pagination in Sessions Tab
**Prerequisites:** 51+ synced sessions

| Step | Action | Expected Result | ✅/❌ | Notes |
|------|--------|----------------|-------|-------|
| 1 | Create 51 sessions (script) | - | | |
| 2 | Open "الحصص" tab | Shows first 50 sessions | | |
| 3 | Scroll to bottom | More sessions load (if implemented) | | |
| 4 | Verify performance | No lag while scrolling | | |

**Result:** [ PASS / FAIL ]

---

## 📊 Test Summary

### Results Matrix
| Test Case | Status | Priority | Notes |
|-----------|--------|----------|-------|
| TC-01 | [ PASS / FAIL ] | HIGH | |
| TC-02 | [ PASS / FAIL ] | HIGH | |
| TC-03 | [ PASS / FAIL ] | MEDIUM | |
| TC-04 | [ PASS / FAIL ] | HIGH | |
| TC-05 | [ PASS / FAIL ] | **CRITICAL** | |
| TC-06 | [ PASS / FAIL ] | HIGH | |
| TC-07 | [ PASS / FAIL ] | MEDIUM | |
| TC-08 | [ PASS / FAIL ] | MEDIUM | |
| TC-09 | [ PASS / FAIL ] | HIGH | |
| TC-10 | [ PASS / FAIL ] | HIGH | |
| TC-11 | [ PASS / FAIL ] | MEDIUM | |
| TC-12 | [ PASS / FAIL ] | HIGH | |
| TC-13 | [ PASS / FAIL ] | LOW | |
| TC-14 | [ PASS / FAIL ] | MEDIUM | |
| TC-15 | [ PASS / FAIL ] | LOW | |

### Overall Status
- **Total Tests:** 15
- **Passed:** ___
- **Failed:** ___
- **Blocked:** ___
- **Pass Rate:** ___%

### Critical Issues Found
1. 
2. 
3. 

### Recommendations
1. 
2. 
3. 

---

## 🔧 Debugging Tips

### Check SQLite Data
```dart
// In your code, add temporary logging:
final sessions = await db.select(db.attendanceSessions).get();
print('All sessions: ${sessions.length}');
for (var s in sessions) {
  print('Session ${s.sessionId}: isActive=${s.isActive}, count=${s.presentCount}');
}
```

### Check Firestore Console
1. Go to Firebase Console
2. Navigate to Firestore Database
3. Check collections:
   - `attendance_sessions`
   - `attendance_records`

### Common Issues & Solutions

**Issue:** Resume dialog doesn't appear
- Check: Is `isActive = true` in SQLite?
- Check: Is `groupId` matching?
- Solution: Run query manually to verify

**Issue:** Sync fails silently
- Check: Internet connection
- Check: Firebase rules
- Check: Console for errors
- Solution: Add try-catch logging

**Issue:** Counter doesn't update
- Check: Is `setState()` called?
- Check: Is `_loadLocalCount()` called?
- Solution: Add print statements

**Issue:** Students don't appear in list
- Check: Is `sessionId` correct?
- Check: Are records in SQLite?
- Solution: Query SQLite directly

---

## 📝 Test Report Template

### Test Session Info
- **Tester:** ___________
- **Date:** ___________
- **Time:** ___________
- **Duration:** ___ minutes
- **Environment:** ___________

### Executive Summary
(Brief overview of testing session)

### Test Results
(Summary of passed/failed tests)

### Issues Found
1. **[Issue Title]**
   - Severity: Critical / High / Medium / Low
   - Description: 
   - Steps to reproduce:
   - Expected:
   - Actual:
   - Screenshot/Video:

### Recommendations
(Suggestions for improvements)

### Sign-off
- **Tester:** ___________
- **Date:** ___________
- **Signature:** ___________

---

**Checklist Version:** 1.0
**Last Updated:** 2026-07-24
**Status:** Ready for Testing 🧪
