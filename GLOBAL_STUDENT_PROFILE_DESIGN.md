# Global Student Profile - Design Document

## 🎯 Core Principle

**A student profile is created ONCE and shared across ALL teachers.**

---

## 📋 Design Requirements

### ✅ Mandatory Requirements

1. **NEVER duplicate student profiles**
2. **One student = One global ID**
3. **One student = One student code**
4. **One student = One QR code**
5. **Data isolation per teacher** (attendance, homework, payments)
6. **Multiple teachers can link to same student**

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                   GLOBAL STUDENT PROFILE                 │
│  Collection: students                                    │
│  ├─ id (Global UUID)                                     │
│  ├─ name                                                 │
│  ├─ phone (UNIQUE INDEX)                                 │
│  ├─ parentPhone (UNIQUE INDEX)                           │
│  ├─ studentCode (6-digit, UNIQUE INDEX)                  │
│  ├─ qrCodeUrl (Unique SHA-256 hash)                      │
│  └─ ... other profile data                               │
└─────────────────────────────────────────────────────────┘
                            │
                            │ LINKS TO
                            ▼
┌─────────────────────────────────────────────────────────┐
│              TEACHER-STUDENT RELATIONSHIPS               │
│  Collection: teacher_student_links                       │
│  ├─ id: {teacherId}_{studentId}                          │
│  ├─ teacherId                                            │
│  ├─ studentId (references global profile)                │
│  ├─ groupId                                              │
│  ├─ isActive                                             │
│  │                                                        │
│  │ DENORMALIZED DATA (for performance):                  │
│  ├─ studentName, studentPhone, studentGrade              │
│  ├─ teacherName, subject                                 │
│  ├─ groupName                                            │
│  │                                                        │
│  │ ISOLATED STATS (per teacher):                         │
│  ├─ Attendance Stats (6 fields)                          │
│  ├─ Homework Stats (4 fields)                            │
│  └─ Payment Stats (3 fields)                             │
└─────────────────────────────────────────────────────────┘
```

---

## 🔍 How It Works

### Scenario 1: First Teacher Creates Student

**Teacher A wants to add a new student:**

1. Teacher A enters student data (name, phone, etc.)
2. System checks: **Does phone exist in `students` collection?**
   - ❌ **NO** → Create new global profile
     - Generate unique student code (6-digit)
     - Generate unique QR code (SHA-256)
     - Save to `students` collection
     - Create link in `teacher_student_links`
   - ✅ **YES** → Student already exists (go to Scenario 2)

**Code Implementation:**
```dart
// In students_remote_datasource.dart

// 1. Check if student exists by phone
final existingStudent = await getStudentByPhone(phone);

if (existingStudent == null) {
  // 2. Create NEW global profile
  final studentCode = await generateStudentCode(); // 6-digit
  final student = StudentModel(
    id: uuid.v4(),
    name: name,
    phone: phone,
    studentCode: studentCode,
    // ... other fields
  );
  await createStudent(student);
  
  // 3. Link to teacher
  await linkStudentToTeacher(
    teacherId: teacherId,
    studentId: student.id,
    groupId: groupId,
  );
} else {
  // Student exists - link only
  await linkStudentToTeacher(
    teacherId: teacherId,
    studentId: existingStudent.id,
    groupId: groupId,
  );
}
```

---

### Scenario 2: Second Teacher Links Existing Student

**Teacher B wants to add the same student:**

1. Teacher B searches by:
   - Student Code, OR
   - Phone Number, OR
   - Parent Phone, OR
   - Scan QR Code

2. System finds existing student profile

3. System checks: **Is student already linked to Teacher B?**
   - ✅ **YES** → Show error "Student already linked"
   - ❌ **NO** → Create new link

4. System creates link in `teacher_student_links`:
   - Links Teacher B to existing student
   - Initializes stats at zero for Teacher B
   - Student now appears in Teacher B's list

**Code Implementation:**
```dart
// Search by student code
final student = await getStudentByCode(studentCode);

if (student != null) {
  // Check if already linked
  final isLinked = await isStudentLinkedToTeacher(
    teacherId: teacherId,
    studentId: student.id,
  );
  
  if (isLinked) {
    throw Exception('Student already linked to this teacher');
  }
  
  // Create new link
  await linkStudentToTeacher(
    teacherId: teacherId,
    studentId: student.id,
    groupId: groupId,
  );
}
```

---

## 🔐 Data Isolation

### Each Teacher Sees ONLY Their Data

**Example: Student "Ahmed" is linked to 3 teachers**

```
Student Profile (Global):
├─ ID: student_123
├─ Name: Ahmed Mohamed
├─ Phone: 01234567890
├─ Student Code: 123456
└─ QR Code: abc123...

Teacher A's View:
├─ Student: Ahmed Mohamed (linked from global)
├─ Group: Group A
├─ Attendance: 85% (Teacher A's sessions only)
├─ Homework: 10 assignments (Teacher A's homework only)
└─ Payments: 2000 EGP (paid to Teacher A only)

Teacher B's View:
├─ Student: Ahmed Mohamed (SAME global profile)
├─ Group: Group C
├─ Attendance: 90% (Teacher B's sessions only)
├─ Homework: 15 assignments (Teacher B's homework only)
└─ Payments: 1500 EGP (paid to Teacher B only)

Teacher C's View:
├─ Student: Ahmed Mohamed (SAME global profile)
├─ Group: Group B
├─ Attendance: 75% (Teacher C's sessions only)
├─ Homework: 8 assignments (Teacher C's homework only)
└─ Payments: 1000 EGP (paid to Teacher C only)
```

**Key Points:**
- ✅ Same student profile
- ✅ Different groups per teacher
- ✅ Separate attendance records
- ✅ Separate homework records
- ✅ Separate payment records
- ✅ Teachers CANNOT see each other's data

---

## 🔗 Relationship Collection

### teacher_student_links

```javascript
{
  id: "{teacherId}_{studentId}",        // Composite key
  teacherId: "teacher_abc",
  studentId: "student_123",             // References global profile
  groupId: "group_xyz",
  linkedAt: timestamp,
  unlinkedAt: timestamp?,
  isActive: true,
  
  // DENORMALIZED DATA (for performance)
  studentName: "Ahmed Mohamed",
  studentPhone: "01234567890",
  studentGrade: "Grade 10",
  studentPhotoUrl: "...",
  teacherName: "Mr. Ali",
  subject: "Mathematics",
  groupName: "Group A",
  
  // ISOLATED STATS (per teacher)
  // Attendance
  totalSessions: 20,
  presentCount: 17,
  absentCount: 2,
  lateCount: 1,
  excusedCount: 0,
  attendanceRate: 85.0,
  
  // Homework
  totalHomework: 10,
  completedHomework: 8,
  pendingHomework: 1,
  overdueHomework: 1,
  
  // Payments
  totalPaid: 2000.0,
  pendingPayments: 500.0,
  totalAmount: 2500.0
}
```

---

## 🔍 Search Methods

### 4 Ways to Find Existing Students

#### 1. Search by Student Code
```dart
Future<StudentModel?> getStudentByCode(String studentCode) async {
  final snapshot = await firestore
    .collection('students')
    .where('studentCode', isEqualTo: studentCode)
    .limit(1)
    .get();
  
  return snapshot.docs.isEmpty 
    ? null 
    : StudentModel.fromFirestore(snapshot.docs.first);
}
```

#### 2. Search by Phone Number
```dart
Future<StudentModel?> getStudentByPhone(String phone) async {
  final snapshot = await firestore
    .collection('students')
    .where('phone', isEqualTo: phone)
    .limit(1)
    .get();
  
  return snapshot.docs.isEmpty 
    ? null 
    : StudentModel.fromFirestore(snapshot.docs.first);
}
```

#### 3. Search by Parent Phone
```dart
Future<StudentModel?> getStudentByParentPhone(String parentPhone) async {
  final snapshot = await firestore
    .collection('students')
    .where('parentPhone', isEqualTo: parentPhone)
    .limit(1)
    .get();
  
  return snapshot.docs.isEmpty 
    ? null 
    : StudentModel.fromFirestore(snapshot.docs.first);
}
```

#### 4. Scan QR Code
```dart
// QR code contains studentId
Future<StudentModel?> getStudentByQR(String qrData) async {
  // Validate and extract studentId from QR
  final studentId = validateAndExtractStudentId(qrData);
  
  final doc = await firestore
    .collection('students')
    .doc(studentId)
    .get();
  
  return doc.exists 
    ? StudentModel.fromFirestore(doc) 
    : null;
}
```

---

## 🔒 Security Rules

### Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Global Student Profiles
    match /students/{studentId} {
      // Any authenticated teacher can read
      allow read: if request.auth != null;
      
      // Only the teacher who has a link can create/update
      allow write: if request.auth != null && 
        exists(/databases/$(database)/documents/teacher_student_links/$(request.auth.uid + '_' + studentId));
    }
    
    // Teacher-Student Links (Data Isolation)
    match /teacher_student_links/{linkId} {
      // Only the teacher who owns this link can read/write
      allow read, write: if request.auth != null && 
        resource.data.teacherId == request.auth.uid;
    }
    
    // Attendance (Isolated per teacher)
    match /attendance/{attendanceId} {
      allow read, write: if request.auth != null && 
        resource.data.teacherId == request.auth.uid;
    }
    
    // Homework (Isolated per teacher)
    match /homework/{homeworkId} {
      allow read, write: if request.auth != null && 
        resource.data.teacherId == request.auth.uid;
    }
    
    // Payments (Isolated per teacher)
    match /payments/{paymentId} {
      allow read, write: if request.auth != null && 
        resource.data.teacherId == request.auth.uid;
    }
  }
}
```

---

## 📊 Database Queries

### Teacher's Student List

```dart
// Get all students linked to this teacher
Future<List<StudentModel>> getTeacherStudents(String teacherId) async {
  // 1. Get student IDs from links
  final linksSnapshot = await firestore
    .collection('teacher_student_links')
    .where('teacherId', isEqualTo: teacherId)
    .where('isActive', isEqualTo: true)
    .get();
  
  final studentIds = linksSnapshot.docs
    .map((doc) => doc.data()['studentId'] as String)
    .toList();
  
  if (studentIds.isEmpty) return [];
  
  // 2. Get student profiles
  final studentsSnapshot = await firestore
    .collection('students')
    .where(FieldPath.documentId, whereIn: studentIds)
    .get();
  
  return studentsSnapshot.docs
    .map((doc) => StudentModel.fromFirestore(doc))
    .toList();
}
```

### Student's Teachers List

```dart
// Get all teachers linked to this student
Future<List<TeacherModel>> getStudentTeachers(String studentId) async {
  final linksSnapshot = await firestore
    .collection('teacher_student_links')
    .where('studentId', isEqualTo: studentId)
    .where('isActive', isEqualTo: true)
    .get();
  
  final teacherIds = linksSnapshot.docs
    .map((doc) => doc.data()['teacherId'] as String)
    .toList();
  
  if (teacherIds.isEmpty) return [];
  
  final teachersSnapshot = await firestore
    .collection('teachers')
    .where(FieldPath.documentId, whereIn: teacherIds)
    .get();
  
  return teachersSnapshot.docs
    .map((doc) => TeacherModel.fromFirestore(doc))
    .toList();
}
```

---

## 🎯 Use Cases

### Use Case 1: New Student (First Teacher)

**Flow:**
1. Teacher A opens "Add Student" form
2. Enters: Name, Phone, Parent Phone, Grade
3. System checks phone in `students` collection
4. **Not found** → Create new profile
5. Generate student code: `123456`
6. Generate QR code: SHA-256 hash
7. Save to `students` collection
8. Create link: Teacher A ↔ Student
9. Success!

### Use Case 2: Existing Student (Second Teacher)

**Flow:**
1. Teacher B opens "Add Student" form
2. Searches by student code: `123456`
3. System finds existing student profile
4. Shows: "Ahmed Mohamed - Grade 10"
5. Teacher B confirms: "Link this student"
6. System checks: Not already linked
7. Create link: Teacher B ↔ Student
8. Initialize stats at zero for Teacher B
9. Success!

### Use Case 3: QR Code Login

**Flow:**
1. Student opens app
2. Scans QR code
3. System extracts studentId from QR
4. Loads global student profile
5. Shows all linked teachers
6. Student selects a teacher
7. Views that teacher's data only

---

## ⚠️ Important Notes

### What Gets Duplicated (Per Teacher-Student Link)
- ✅ Attendance records
- ✅ Homework assignments
- ✅ Payment records
- ✅ Reports
- ✅ Statistics (denormalized)
- ✅ Group assignment

### What NEVER Gets Duplicated (Global)
- ❌ Student name
- ❌ Student phone
- ❌ Student code
- ❌ QR code
- ❌ Parent phone
- ❌ Birth date
- ❌ Profile photo
- ❌ Basic profile data

---

## 🚀 Benefits

### For Students
✅ **One code for all teachers**  
✅ **One QR for all teachers**  
✅ **Single profile to manage**  
✅ **Easy to switch teachers**  

### For Teachers
✅ **No duplicate students**  
✅ **Easy to find existing students**  
✅ **Data isolation (privacy)**  
✅ **Independent stats per teacher**  

### For System
✅ **Reduced storage**  
✅ **Data consistency**  
✅ **Easier management**  
✅ **Scalable architecture**  

---

## 📝 Implementation Checklist

- ✅ Global student profile collection
- ✅ Student code generation (6-digit)
- ✅ QR code generation (SHA-256)
- ✅ Phone number unique check
- ✅ Teacher-student link collection
- ✅ Search by student code
- ✅ Search by phone
- ✅ Search by parent phone
- ✅ QR scan integration
- ✅ Data isolation per teacher
- ✅ Denormalized stats
- ✅ Firestore security rules (documented)
- ✅ UI for linking existing students
- ✅ Duplicate prevention logic

---

## 🎓 Key Principles

1. **Single Source of Truth**
   - One student profile = One truth
   - Update once, reflect everywhere

2. **Data Isolation**
   - Each teacher owns their data
   - No cross-teacher visibility
   - Privacy by design

3. **Performance Optimization**
   - Denormalized data for speed
   - Pre-calculated statistics
   - Minimal Firestore reads

4. **Scalability**
   - Unlimited teachers per student
   - Unlimited students per teacher
   - Efficient queries

---

## 📞 Developer Guide

### Adding a New Student

```dart
// Check if exists
final existing = await getStudentByPhone(phone);

if (existing != null) {
  // Student exists - link only
  await linkStudentToTeacher(
    teacherId: currentTeacherId,
    studentId: existing.id,
    groupId: selectedGroupId,
  );
} else {
  // Create new + link
  final code = await generateStudentCode();
  final student = StudentModel(...);
  await createStudent(student);
  await linkStudentToTeacher(...);
}
```

### Searching for Student

```dart
// By code
final student = await getStudentByCode('123456');

// By phone
final student = await getStudentByPhone('01234567890');

// By QR
final student = await getStudentByQR(qrData);
```

### Getting Teacher's Students

```dart
// Automatically filters by teacherId
final students = await getStudents(
  teacherId: currentTeacherId,
  limit: 20,
);
```

---

**Status:** ✅ Fully Implemented  
**Version:** 1.0.0  
**Last Updated:** July 18, 2026  
**Architecture:** Production Ready
