# ProfZone - API Contracts & Firestore Schema

## Collections Structure

### 1. Users Collection (`users`)

Base collection for all users in the system.

```json
{
  "id": "string (document ID)",
  "email": "string",
  "name": "string",
  "role": "admin | teacher | student | parent",
  "phoneNumber": "string?",
  "profileImageUrl": "string?",
  "isActive": "boolean",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 2. Students Collection (`students`)

```json
{
  "id": "string (document ID)",
  "userId": "string (ref to users)",
  "studentCode": "string (unique)",
  "grade": "string",
  "classRoom": "string",
  "parentId": "string? (ref to parents)",
  "enrollmentDate": "timestamp",
  "dateOfBirth": "timestamp",
  "address": "string",
  "nationalId": "string",
  "isActive": "boolean",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 3. Teachers Collection (`teachers`)

```json
{
  "id": "string (document ID)",
  "userId": "string (ref to users)",
  "teacherCode": "string (unique)",
  "subject": "string",
  "specialization": "string",
  "hireDate": "timestamp",
  "nationalId": "string",
  "isActive": "boolean",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 4. Parents Collection (`parents`)

```json
{
  "id": "string (document ID)",
  "userId": "string (ref to users)",
  "nationalId": "string",
  "studentIds": "array<string> (refs to students)",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 5. Courses Collection (`courses`)

```json
{
  "id": "string (document ID)",
  "name": "string",
  "code": "string (unique)",
  "description": "string",
  "teacherId": "string (ref to teachers)",
  "grade": "string",
  "subject": "string",
  "imageUrl": "string?",
  "schedule": [
    {
      "dayOfWeek": "number (1-7)",
      "startTime": "string (HH:mm)",
      "endTime": "string (HH:mm)",
      "room": "string"
    }
  ],
  "enrolledStudents": "array<string> (refs to students)",
  "maxStudents": "number",
  "isActive": "boolean",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 6. Attendance Collection (`attendance`)

```json
{
  "id": "string (document ID)",
  "courseId": "string (ref to courses)",
  "studentId": "string (ref to students)",
  "teacherId": "string (ref to teachers)",
  "date": "timestamp",
  "status": "present | absent | late | excused",
  "notes": "string?",
  "markedAt": "timestamp",
  "markedBy": "string (userId)",
  "syncStatus": "synced | pending | failed",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

**Indexes:**
- `courseId, date`
- `studentId, date`
- `syncStatus`

### 7. Exams Collection (`exams`)

```json
{
  "id": "string (document ID)",
  "courseId": "string (ref to courses)",
  "title": "string",
  "description": "string",
  "type": "quiz | midterm | final | assignment",
  "totalMarks": "number",
  "passingMarks": "number",
  "examDate": "timestamp",
  "duration": "number (minutes)",
  "instructions": "string?",
  "attachments": [
    {
      "name": "string",
      "url": "string",
      "size": "number"
    }
  ],
  "isPublished": "boolean",
  "createdBy": "string (userId)",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 8. Grades Collection (`grades`)

```json
{
  "id": "string (document ID)",
  "examId": "string (ref to exams)",
  "studentId": "string (ref to students)",
  "courseId": "string (ref to courses)",
  "marksObtained": "number",
  "totalMarks": "number",
  "percentage": "number",
  "grade": "string (A+, A, B+, etc.)",
  "remarks": "string?",
  "gradedBy": "string (userId)",
  "gradedAt": "timestamp",
  "isPublished": "boolean",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

**Indexes:**
- `studentId, courseId`
- `examId, studentId`

### 9. Notifications Collection (`notifications`)

```json
{
  "id": "string (document ID)",
  "userId": "string (ref to users)",
  "title": "string",
  "body": "string",
  "type": "attendance | exam | grade | announcement | message",
  "data": "map<string, dynamic>",
  "isRead": "boolean",
  "sentAt": "timestamp",
  "readAt": "timestamp?",
  "createdAt": "timestamp"
}
```

**Indexes:**
- `userId, isRead`
- `userId, sentAt`

### 10. Messages Collection (`messages`)

```json
{
  "id": "string (document ID)",
  "conversationId": "string",
  "senderId": "string (ref to users)",
  "receiverId": "string (ref to users)",
  "content": "string",
  "type": "text | image | file",
  "attachmentUrl": "string?",
  "isRead": "boolean",
  "sentAt": "timestamp",
  "readAt": "timestamp?",
  "createdAt": "timestamp"
}
```

**Indexes:**
- `conversationId, sentAt`
- `senderId, receiverId`

## Firebase Storage Structure

```
/
├── profile_images/
│   └── {userId}/
│       └── profile.jpg
├── course_images/
│   └── {courseId}/
│       └── cover.jpg
├── exam_files/
│   └── {examId}/
│       ├── questions.pdf
│       └── attachments/
├── assignments/
│   └── {assignmentId}/
│       └── submissions/
│           └── {studentId}/
```

## Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isSignedIn() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth.uid == userId;
    }
    
    function hasRole(role) {
      return request.auth.token.role == role;
    }
    
    function hasAnyRole(roles) {
      return request.auth.token.role in roles;
    }
    
    // Users
    match /users/{userId} {
      allow read: if isSignedIn();
      allow write: if isOwner(userId) || hasRole('admin');
    }
    
    // Students
    match /students/{studentId} {
      allow read: if isSignedIn();
      allow create: if hasAnyRole(['admin', 'teacher']);
      allow update: if hasAnyRole(['admin', 'teacher']) || isOwner(resource.data.userId);
      allow delete: if hasRole('admin');
    }
    
    // Teachers
    match /teachers/{teacherId} {
      allow read: if isSignedIn();
      allow write: if hasRole('admin');
    }
    
    // Parents
    match /parents/{parentId} {
      allow read: if isSignedIn();
      allow write: if hasRole('admin') || isOwner(resource.data.userId);
    }
    
    // Courses
    match /courses/{courseId} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']);
    }
    
    // Attendance
    match /attendance/{attendanceId} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']);
    }
    
    // Exams
    match /exams/{examId} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']);
    }
    
    // Grades
    match /grades/{gradeId} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']);
    }
    
    // Notifications
    match /notifications/{notificationId} {
      allow read: if isOwner(resource.data.userId);
      allow create: if hasAnyRole(['admin', 'teacher']);
      allow update: if isOwner(resource.data.userId);
      allow delete: if isOwner(resource.data.userId) || hasRole('admin');
    }
    
    // Messages
    match /messages/{messageId} {
      allow read: if isOwner(resource.data.senderId) || isOwner(resource.data.receiverId);
      allow create: if isSignedIn();
      allow update: if isOwner(resource.data.receiverId);
      allow delete: if isOwner(resource.data.senderId) || hasRole('admin');
    }
  }
}
```

## Firebase Storage Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    function isSignedIn() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth.uid == userId;
    }
    
    function hasRole(role) {
      return request.auth.token.role == role;
    }
    
    function hasAnyRole(roles) {
      return request.auth.token.role in roles;
    }
    
    function isValidImageType() {
      return request.resource.contentType.matches('image/.*');
    }
    
    function isValidFileSize(maxSizeMB) {
      return request.resource.size < maxSizeMB * 1024 * 1024;
    }
    
    // Profile images
    match /profile_images/{userId}/{allPaths=**} {
      allow read: if isSignedIn();
      allow write: if isOwner(userId) && isValidImageType() && isValidFileSize(5);
    }
    
    // Course images
    match /course_images/{courseId}/{allPaths=**} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']) && isValidImageType() && isValidFileSize(10);
    }
    
    // Exam files
    match /exam_files/{examId}/{allPaths=**} {
      allow read: if isSignedIn();
      allow write: if hasAnyRole(['admin', 'teacher']) && isValidFileSize(50);
    }
    
    // Assignments
    match /assignments/{assignmentId}/{allPaths=**} {
      allow read: if isSignedIn();
      allow write: if isSignedIn() && isValidFileSize(20);
    }
  }
}
```

## Query Patterns

### Get Student Attendance
```dart
final query = firestore
    .collection('attendance')
    .where('studentId', isEqualTo: studentId)
    .where('date', isGreaterThanOrEqualTo: startDate)
    .where('date', isLessThanOrEqualTo: endDate)
    .orderBy('date', descending: true);
```

### Get Course Students
```dart
final query = firestore
    .collection('students')
    .where('id', whereIn: course.enrolledStudents);
```

### Get Student Grades
```dart
final query = firestore
    .collection('grades')
    .where('studentId', isEqualTo: studentId)
    .where('courseId', isEqualTo: courseId)
    .orderBy('gradedAt', descending: true);
```

### Pagination Pattern
```dart
Query query = collection.orderBy('createdAt', descending: true).limit(20);

if (lastDocument != null) {
  query = query.startAfterDocument(lastDocument);
}

final snapshot = await query.get();
```

## Cloud Functions (Future Implementation)

### Send Notification
```typescript
exports.sendNotification = functions.firestore
    .document('notifications/{notificationId}')
    .onCreate(async (snap, context) => {
        const notification = snap.data();
        // Send FCM notification
    });
```

### Calculate Grade
```typescript
exports.calculateGrade = functions.firestore
    .document('grades/{gradeId}')
    .onCreate(async (snap, context) => {
        const grade = snap.data();
        const percentage = (grade.marksObtained / grade.totalMarks) * 100;
        // Calculate letter grade
    });
```

## Error Codes

```dart
// Authentication
'auth/user-not-found': 'No user found with this email'
'auth/wrong-password': 'Wrong password provided'
'auth/invalid-email': 'Invalid email address'
'auth/user-disabled': 'This user account has been disabled'

// Firestore
'permission-denied': 'You don't have permission to access this resource'
'not-found': 'Resource not found'
'already-exists': 'Resource already exists'
'failed-precondition': 'Operation failed due to precondition'

// Storage
'storage/unauthorized': 'User is not authorized to perform the operation'
'storage/object-not-found': 'File does not exist'
'storage/quota-exceeded': 'Storage quota exceeded'
```
