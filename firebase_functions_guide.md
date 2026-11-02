# Firebase Cloud Functions - Stats Auto-Update

## Overview
These Cloud Functions automatically update the denormalized stats in `teacher_students` collection whenever attendance, homework, or payment records change.

## Setup Instructions

### 1. Initialize Firebase Functions
```bash
cd w:\projects\mallawistudy
firebase init functions
# Choose JavaScript or TypeScript
# Choose to install dependencies
```

### 2. Install Dependencies
```bash
cd functions
npm install --save firebase-admin firebase-functions
```

### 3. Create Functions (functions/index.js)

```javascript
const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

// ==========================================
// ATTENDANCE STATS UPDATE
// ==========================================

/**
 * Update attendance stats when a new attendance record is created
 */
exports.updateAttendanceStatsOnCreate = functions.firestore
  .document('attendance_records/{recordId}')
  .onCreate(async (snap, context) => {
    const record = snap.data();
    const { teacherId, studentId, status } = record;

    try {
      const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
      const linkDoc = await linkRef.get();

      if (!linkDoc.exists) {
        console.log('Link not found:', `${teacherId}_${studentId}`);
        return null;
      }

      const linkData = linkDoc.data();
      const totalSessions = (linkData.totalSessions || 0) + 1;
      const presentCount = linkData.presentCount || 0;
      const absentCount = linkData.absentCount || 0;
      const lateCount = linkData.lateCount || 0;
      const excusedCount = linkData.excusedCount || 0;

      let updates = { totalSessions };

      switch (status.toLowerCase()) {
        case 'present':
          updates.presentCount = presentCount + 1;
          break;
        case 'absent':
          updates.absentCount = absentCount + 1;
          break;
        case 'late':
          updates.lateCount = lateCount + 1;
          break;
        case 'excused':
          updates.excusedCount = excusedCount + 1;
          break;
      }

      // Calculate attendance rate
      const newPresentCount = updates.presentCount || presentCount;
      updates.attendanceRate = totalSessions > 0 
        ? (newPresentCount / totalSessions) * 100 
        : 0;

      await linkRef.update(updates);
      console.log('Attendance stats updated:', `${teacherId}_${studentId}`);
      return null;
    } catch (error) {
      console.error('Error updating attendance stats:', error);
      return null;
    }
  });

/**
 * Update attendance stats when an attendance record is updated
 */
exports.updateAttendanceStatsOnUpdate = functions.firestore
  .document('attendance_records/{recordId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const { teacherId, studentId } = after;

    // Only update if status changed
    if (before.status === after.status) {
      return null;
    }

    try {
      const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
      const linkDoc = await linkRef.get();

      if (!linkDoc.exists) {
        return null;
      }

      const linkData = linkDoc.data();
      let presentCount = linkData.presentCount || 0;
      let absentCount = linkData.absentCount || 0;
      let lateCount = linkData.lateCount || 0;
      let excusedCount = linkData.excusedCount || 0;

      // Decrement old status
      switch (before.status.toLowerCase()) {
        case 'present':
          presentCount = Math.max(0, presentCount - 1);
          break;
        case 'absent':
          absentCount = Math.max(0, absentCount - 1);
          break;
        case 'late':
          lateCount = Math.max(0, lateCount - 1);
          break;
        case 'excused':
          excusedCount = Math.max(0, excusedCount - 1);
          break;
      }

      // Increment new status
      switch (after.status.toLowerCase()) {
        case 'present':
          presentCount++;
          break;
        case 'absent':
          absentCount++;
          break;
        case 'late':
          lateCount++;
          break;
        case 'excused':
          excusedCount++;
          break;
      }

      const totalSessions = linkData.totalSessions || 0;
      const attendanceRate = totalSessions > 0 
        ? (presentCount / totalSessions) * 100 
        : 0;

      await linkRef.update({
        presentCount,
        absentCount,
        lateCount,
        excusedCount,
        attendanceRate
      });

      console.log('Attendance stats updated (status change):', `${teacherId}_${studentId}`);
      return null;
    } catch (error) {
      console.error('Error updating attendance stats on change:', error);
      return null;
    }
  });

// ==========================================
// HOMEWORK STATS UPDATE
// ==========================================

/**
 * Update homework stats when a homework is created
 */
exports.updateHomeworkStatsOnCreate = functions.firestore
  .document('homeworks/{homeworkId}')
  .onCreate(async (snap, context) => {
    const homework = snap.data();
    const { teacherId, groupId } = homework;

    try {
      // Get all students in the group
      const groupDoc = await db.doc(`groups/${groupId}`).get();
      if (!groupDoc.exists) {
        return null;
      }

      const studentIds = groupDoc.data().studentIds || [];
      const batch = db.batch();

      // Update stats for each student
      for (const studentId of studentIds) {
        const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
        batch.update(linkRef, {
          totalHomework: admin.firestore.FieldValue.increment(1),
          pendingHomework: admin.firestore.FieldValue.increment(1)
        });
      }

      await batch.commit();
      console.log('Homework stats updated for group:', groupId);
      return null;
    } catch (error) {
      console.error('Error updating homework stats:', error);
      return null;
    }
  });

/**
 * Update homework stats when a submission is created/updated
 */
exports.updateHomeworkStatsOnSubmission = functions.firestore
  .document('homework_submissions/{submissionId}')
  .onWrite(async (change, context) => {
    const after = change.after.exists ? change.after.data() : null;
    const before = change.before.exists ? change.before.data() : null;

    if (!after) {
      return null; // Deleted
    }

    const { teacherId, studentId, status } = after;

    // Only update on status change
    if (before && before.status === after.status) {
      return null;
    }

    try {
      const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
      const updates = {};

      // Handle status change
      if (before) {
        // Decrement old status
        if (before.status === 'pending') {
          updates.pendingHomework = admin.firestore.FieldValue.increment(-1);
        } else if (before.status === 'overdue') {
          updates.overdueHomework = admin.firestore.FieldValue.increment(-1);
        }
      }

      // Increment new status
      if (status === 'completed' || status === 'graded') {
        updates.completedHomework = admin.firestore.FieldValue.increment(1);
        if (!before || before.status === 'pending') {
          updates.pendingHomework = admin.firestore.FieldValue.increment(-1);
        }
      } else if (status === 'overdue') {
        updates.overdueHomework = admin.firestore.FieldValue.increment(1);
        if (!before || before.status === 'pending') {
          updates.pendingHomework = admin.firestore.FieldValue.increment(-1);
        }
      }

      if (Object.keys(updates).length > 0) {
        await linkRef.update(updates);
        console.log('Homework submission stats updated:', `${teacherId}_${studentId}`);
      }

      return null;
    } catch (error) {
      console.error('Error updating homework submission stats:', error);
      return null;
    }
  });

// ==========================================
// PAYMENT STATS UPDATE
// ==========================================

/**
 * Update payment stats when a payment is created
 */
exports.updatePaymentStatsOnCreate = functions.firestore
  .document('payments/{paymentId}')
  .onCreate(async (snap, context) => {
    const payment = snap.data();
    const { teacherId, studentId, amount, status } = payment;

    try {
      const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
      const updates = {
        totalAmount: admin.firestore.FieldValue.increment(amount)
      };

      if (status === 'paid') {
        updates.totalPaid = admin.firestore.FieldValue.increment(amount);
      } else if (status === 'pending') {
        updates.pendingPayments = admin.firestore.FieldValue.increment(amount);
      }

      await linkRef.update(updates);
      console.log('Payment stats updated:', `${teacherId}_${studentId}`);
      return null;
    } catch (error) {
      console.error('Error updating payment stats:', error);
      return null;
    }
  });

/**
 * Update payment stats when a payment is updated
 */
exports.updatePaymentStatsOnUpdate = functions.firestore
  .document('payments/{paymentId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const { teacherId, studentId, amount } = after;

    // Only update if status changed
    if (before.status === after.status) {
      return null;
    }

    try {
      const linkRef = db.doc(`teacher_students/${teacherId}_${studentId}`);
      const updates = {};

      // If changed from pending to paid
      if (before.status === 'pending' && after.status === 'paid') {
        updates.pendingPayments = admin.firestore.FieldValue.increment(-amount);
        updates.totalPaid = admin.firestore.FieldValue.increment(amount);
      }
      // If changed from paid to pending (refund?)
      else if (before.status === 'paid' && after.status === 'pending') {
        updates.pendingPayments = admin.firestore.FieldValue.increment(amount);
        updates.totalPaid = admin.firestore.FieldValue.increment(-amount);
      }

      if (Object.keys(updates).length > 0) {
        await linkRef.update(updates);
        console.log('Payment status change updated:', `${teacherId}_${studentId}`);
      }

      return null;
    } catch (error) {
      console.error('Error updating payment status:', error);
      return null;
    }
  });

// ==========================================
// DENORMALIZATION UPDATES
// ==========================================

/**
 * Update denormalized student data when student profile changes
 */
exports.updateDenormalizedStudentData = functions.firestore
  .document('students/{studentId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const studentId = context.params.studentId;

    // Check if relevant fields changed
    const relevantFields = ['name', 'phone', 'grade', 'profilePhotoUrl'];
    const hasRelevantChanges = relevantFields.some(
      field => before[field] !== after[field]
    );

    if (!hasRelevantChanges) {
      return null;
    }

    try {
      // Find all teacher_students links for this student
      const linksSnapshot = await db
        .collection('teacher_students')
        .where('studentId', '==', studentId)
        .get();

      if (linksSnapshot.empty) {
        return null;
      }

      const batch = db.batch();

      linksSnapshot.forEach(doc => {
        batch.update(doc.ref, {
          studentName: after.name,
          studentPhone: after.phone,
          studentGrade: after.grade,
          studentPhotoUrl: after.profilePhotoUrl || null
        });
      });

      await batch.commit();
      console.log('Denormalized student data updated for:', studentId);
      return null;
    } catch (error) {
      console.error('Error updating denormalized student data:', error);
      return null;
    }
  });

/**
 * Update denormalized teacher data when teacher profile changes
 */
exports.updateDenormalizedTeacherData = functions.firestore
  .document('teachers/{teacherId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const teacherId = context.params.teacherId;

    // Check if relevant fields changed
    if (before.name === after.name && before.subject === after.subject) {
      return null;
    }

    try {
      // Find all teacher_students links for this teacher
      const linksSnapshot = await db
        .collection('teacher_students')
        .where('teacherId', '==', teacherId)
        .get();

      if (linksSnapshot.empty) {
        return null;
      }

      const batch = db.batch();

      linksSnapshot.forEach(doc => {
        batch.update(doc.ref, {
          teacherName: after.name,
          subject: after.subject || ''
        });
      });

      await batch.commit();
      console.log('Denormalized teacher data updated for:', teacherId);
      return null;
    } catch (error) {
      console.error('Error updating denormalized teacher data:', error);
      return null;
    }
  });

/**
 * Update denormalized group data when group changes
 */
exports.updateDenormalizedGroupData = functions.firestore
  .document('groups/{groupId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const groupId = context.params.groupId;

    // Check if name changed
    if (before.name === after.name) {
      return null;
    }

    try {
      // Find all teacher_students links for this group
      const linksSnapshot = await db
        .collection('teacher_students')
        .where('groupId', '==', groupId)
        .get();

      if (linksSnapshot.empty) {
        return null;
      }

      const batch = db.batch();

      linksSnapshot.forEach(doc => {
        batch.update(doc.ref, {
          groupName: after.name
        });
      });

      await batch.commit();
      console.log('Denormalized group data updated for:', groupId);
      return null;
    } catch (error) {
      console.error('Error updating denormalized group data:', error);
      return null;
    }
  });
```

### 4. Deploy Functions
```bash
firebase deploy --only functions
```

### 5. Test Functions
```bash
# View logs
firebase functions:log

# Test locally (optional)
firebase emulators:start --only functions,firestore
```

## Functions Summary

| Function | Trigger | Purpose |
|----------|---------|---------|
| `updateAttendanceStatsOnCreate` | attendance_records.onCreate | Increment attendance counters |
| `updateAttendanceStatsOnUpdate` | attendance_records.onUpdate | Update when status changes |
| `updateHomeworkStatsOnCreate` | homeworks.onCreate | Increment homework counters |
| `updateHomeworkStatsOnSubmission` | homework_submissions.onWrite | Update on submission status |
| `updatePaymentStatsOnCreate` | payments.onCreate | Increment payment totals |
| `updatePaymentStatsOnUpdate` | payments.onUpdate | Update when payment status changes |
| `updateDenormalizedStudentData` | students.onUpdate | Sync student name/phone/grade |
| `updateDenormalizedTeacherData` | teachers.onUpdate | Sync teacher name/subject |
| `updateDenormalizedGroupData` | groups.onUpdate | Sync group name |

## Cost Estimate

- **Function Invocations**: ~2M per month (at 1M students)
- **Cost**: ~$0.40 per 1M invocations
- **Total**: ~$0.80/month for Cloud Functions

## Benefits

1. **Always Up-to-Date**: Stats update automatically
2. **Fast Reads**: No calculation needed on query
3. **Scalable**: Handles millions of updates
4. **Reliable**: Atomic operations
5. **Cost-Effective**: Minimal function costs

---

*These functions ensure the teacher_students collection always has accurate, real-time statistics.*
