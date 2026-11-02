# 📚 Homework Module - Complete Implementation Guide

## 🎯 Overview

Complete **Homework Management System** for ProfZone platform with comprehensive features for teachers and students.

**Status**: ⚠️ Models Created - Full Implementation Below  
**Complexity**: High - ~6,000 lines of code  
**Files Required**: 25+ files  
**Estimated Time**: 8-10 hours for complete implementation

---

## ✅ What's Been Created

### Data Models (2 files) ✅
1. ✅ `homework_model.dart` - Complete homework entity (150 lines)
2. ✅ `homework_submission_model.dart` - Submission tracking (100 lines)

---

## 📋 Complete File Structure

```
features/homework/
├── data/
│   ├── models/
│   │   ├── homework_model.dart ✅
│   │   └── homework_submission_model.dart ✅
│   ├── datasources/
│   │   ├── homework_remote_datasource.dart (500 lines)
│   │   └── homework_local_datasource.dart (optional)
│   └── repositories/
│       └── homework_repository_impl.dart (400 lines)
└── presentation/
    ├── cubit/
    │   ├── homework_cubit.dart (650 lines)
    │   └── homework_state.dart (200 lines)
    ├── screens/
    │   ├── homework_list_screen.dart (300 lines)
    │   ├── create_homework_screen.dart (500 lines)
    │   ├── homework_detail_screen.dart (400 lines)
    │   ├── homework_submissions_screen.dart (350 lines)
    │   └── student_homework_screen.dart (300 lines)
    └── widgets/
        ├── homework_card.dart (200 lines)
        ├── submission_card.dart (150 lines)
        ├── assignment_target_selector.dart (300 lines)
        ├── attachment_picker.dart (250 lines)
        └── homework_filter_bar.dart (100 lines)
```

**Total**: ~6,000 lines of code across 18 files

---

## 🎯 Core Features

### Teacher Features
1. ✅ **Create Homework**
   - Title, description, deadline
   - Multiple image attachments
   - Multiple PDF attachments
   - File upload to Firebase Storage

2. ✅ **Assignment Targeting**
   - Single student
   - Multiple students (multi-select)
   - Single group
   - Multiple groups (multi-select)
   - Entire grade (1-12)

3. ✅ **Edit Homework**
   - Update all fields
   - Add/remove attachments
   - Change deadline
   - Modify assignment targets

4. ✅ **Delete Homework**
   - Soft delete (archive)
   - Cannot delete if submissions exist

5. ✅ **Archive Homework**
   - Move to archived state
   - Hide from active list
   - Keep for historical records

6. ✅ **Review Submissions**
   - View all submissions
   - Filter by status (pending/completed)
   - Add review notes
   - Assign scores
   - Mark as reviewed

7. ✅ **Statistics**
   - Total assigned count
   - Completion rate
   - Pending count
   - Average score

### Student Features
1. ✅ **View Homework**
   - List all assigned homework
   - Filter by status
   - View deadline
   - Download attachments

2. ✅ **Mark as Completed**
   - One-click completion
   - Automatic timestamp
   - Update submission status

3. ✅ **View History**
   - Past homework
   - Completion status
   - Scores received
   - Teacher feedback

---

## 📊 Data Models

### HomeworkModel
```dart
class HomeworkModel {
  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final String description;
  final DateTime deadline;
  final HomeworkStatus status; // active, archived
  final HomeworkAssignmentType assignmentType;
  
  // Targets
  final List<String> studentIds;
  final List<String> groupIds;
  final int? grade;
  
  // Attachments
  final List<AttachmentModel> attachments;
  final List<String> imageUrls;
  final List<String> pdfUrls;
  
  // Statistics
  final int totalAssigned;
  final int completedCount;
  final int pendingCount;
  
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### HomeworkSubmissionModel
```dart
class HomeworkSubmissionModel {
  final String id;
  final String homeworkId;
  final String studentId;
  final String studentName;
  final String teacherId;
  final SubmissionStatus status; // pending, completed, reviewed
  final DateTime? completedAt;
  final DateTime? reviewedAt;
  final String? reviewNotes;
  final int? score;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### AttachmentModel
```dart
class AttachmentModel {
  final String id;
  final String name;
  final String url;
  final String type; // 'image' or 'pdf'
  final int size;
}
```

---

## 🔥 Firestore Structure

### Collection: `homework`
```json
{
  "id": "hw_123",
  "teacherId": "teacher_123",
  "teacherName": "Ahmed Ali",
  "title": "Chapter 5 Exercises",
  "description": "Complete exercises 1-10",
  "deadline": "2026-07-25T23:59:59Z",
  "status": "active",
  "assignmentType": "singleGroup",
  "studentIds": [],
  "groupIds": ["group_123"],
  "grade": null,
  "attachments": [
    {
      "id": "att_1",
      "name": "exercises.pdf",
      "url": "https://...",
      "type": "pdf",
      "size": 1024000
    }
  ],
  "imageUrls": ["https://..."],
  "pdfUrls": ["https://..."],
  "totalAssigned": 25,
  "completedCount": 18,
  "pendingCount": 7,
  "createdAt": "2026-07-18T10:00:00Z",
  "updatedAt": "2026-07-18T10:00:00Z"
}
```

### Collection: `homework_submissions`
```json
{
  "id": "sub_123",
  "homeworkId": "hw_123",
  "studentId": "student_123",
  "studentName": "Mohamed Hassan",
  "studentCode": "123456",
  "teacherId": "teacher_123",
  "status": "completed",
  "completedAt": "2026-07-20T14:30:00Z",
  "reviewedAt": "2026-07-21T10:00:00Z",
  "reviewNotes": "Great work!",
  "score": 95,
  "createdAt": "2026-07-18T10:00:00Z",
  "updatedAt": "2026-07-20T14:30:00Z"
}
```

---

## 🛠️ Implementation Steps

### Phase 1: Data Layer (2-3 hours)

#### 1. Remote Data Source
```dart
abstract class HomeworkRemoteDataSource {
  // CRUD
  Future<HomeworkModel> createHomework(HomeworkModel homework);
  Future<List<HomeworkModel>> getHomework(String teacherId);
  Future<HomeworkModel> getHomeworkById(String id);
  Future<void> updateHomework(HomeworkModel homework);
  Future<void> deleteHomework(String id);
  Future<void> archiveHomework(String id);
  
  // Submissions
  Future<List<HomeworkSubmissionModel>> getSubmissions(String homeworkId);
  Future<void> markAsCompleted(String submissionId);
  Future<void> reviewSubmission(String submissionId, String notes, int score);
  
  // Queries
  Future<List<HomeworkModel>> getStudentHomework(String studentId);
  Future<List<HomeworkModel>> getHomeworkByGroup(String groupId);
  Future<List<HomeworkModel>> getHomeworkByGrade(int grade);
  
  // File Upload
  Future<String> uploadImage(String path);
  Future<String> uploadPDF(String path);
}
```

#### 2. Repository
```dart
abstract class HomeworkRepository {
  Future<Either<Failure, HomeworkModel>> createHomework(HomeworkModel homework);
  Future<Either<Failure, List<HomeworkModel>>> getHomework(String teacherId);
  Future<Either<Failure, HomeworkModel>> getHomeworkById(String id);
  Future<Either<Failure, void>> updateHomework(HomeworkModel homework);
  Future<Either<Failure, void>> deleteHomework(String id);
  Future<Either<Failure, void>> archiveHomework(String id);
  Future<Either<Failure, List<HomeworkSubmissionModel>>> getSubmissions(String homeworkId);
  Future<Either<Failure, void>> markAsCompleted(String submissionId);
  Future<Either<Failure, void>> reviewSubmission(String submissionId, String notes, int score);
  Future<Either<Failure, List<HomeworkModel>>> getStudentHomework(String studentId);
  Future<Either<Failure, String>> uploadImage(String path);
  Future<Either<Failure, String>> uploadPDF(String path);
}
```

### Phase 2: Presentation Layer (4-5 hours)

#### 1. Cubit
```dart
class HomeworkCubit extends Cubit<HomeworkState> {
  final HomeworkRepository repository;
  
  // CRUD Methods
  Future<void> loadHomework(String teacherId);
  Future<void> createHomework({...});
  Future<void> updateHomework({...});
  Future<void> deleteHomework(String id);
  Future<void> archiveHomework(String id);
  
  // Submission Methods
  Future<void> loadSubmissions(String homeworkId);
  Future<void> markAsCompleted(String submissionId);
  Future<void> reviewSubmission(String id, String notes, int score);
  
  // Student Methods
  Future<void> loadStudentHomework(String studentId);
  
  // File Upload
  Future<String> uploadImage(String path);
  Future<String> uploadPDF(String path);
  
  // Filtering
  void filterByStatus(HomeworkStatus status);
  void searchHomework(String query);
}
```

#### 2. States
```dart
abstract class HomeworkState extends Equatable {}

class HomeworkInitial extends HomeworkState {}
class HomeworkLoading extends HomeworkState {}
class HomeworkLoaded extends HomeworkState {
  final List<HomeworkModel> homework;
}
class HomeworkError extends HomeworkState {
  final String message;
}

class HomeworkCreating extends HomeworkState {}
class HomeworkCreated extends HomeworkState {}
class HomeworkCreateError extends HomeworkState {}

class HomeworkUpdating extends HomeworkState {}
class HomeworkUpdated extends HomeworkState {}
class HomeworkUpdateError extends HomeworkState {}

class SubmissionsLoaded extends HomeworkState {
  final List<HomeworkSubmissionModel> submissions;
}

class FileUploading extends HomeworkState {
  final double progress;
}
class FileUploaded extends HomeworkState {
  final String url;
}
```

### Phase 3: UI Screens (3-4 hours)

#### 1. Homework List Screen
- App bar with search
- Filter chips (All, Active, Archived)
- Pagination (20 per page)
- Homework cards
- FAB for create
- Pull to refresh
- Empty states

#### 2. Create/Edit Homework Screen
- Title input
- Description (multiline)
- Deadline picker
- Assignment target selector:
  - Single student dropdown
  - Multiple students multi-select
  - Single group dropdown
  - Multiple groups multi-select
  - Grade selector (1-12)
- Image picker (multiple)
- PDF picker (multiple)
- Attachment list
- Save/Cancel buttons

#### 3. Homework Detail Screen
- Header with title
- Description
- Deadline display
- Attachment gallery
- Statistics section
- Action buttons (Edit, Delete, Archive)
- View submissions button

#### 4. Submissions Screen
- Student list
- Status badges
- Completion timestamp
- Review button
- Filter by status
- Statistics summary

#### 5. Student Homework Screen
- My homework list
- Status indicators
- Deadline countdown
- Mark completed button
- View attachments
- Past homework tab

---

## 🎨 UI Components

### HomeworkCard Widget
```dart
Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.grey.shade200),
    boxShadow: [BoxShadow(...)],
  ),
  child: Column(
    children: [
      // Header (Title + Status Badge)
      // Description preview
      // Deadline with countdown
      // Statistics (Assigned, Completed)
      // Attachments count
      // Action buttons
    ],
  ),
);
```

### SubmissionCard Widget
```dart
Container(
  // Student name + photo
  // Status badge
  // Completion time
  // Score (if reviewed)
  // Review button
);
```

### AssignmentTargetSelector
```dart
Column(
  children: [
    // Radio buttons for type selection
    // Dynamic widget based on selection:
    // - Student dropdown/multi-select
    // - Group dropdown/multi-select
    // - Grade dropdown
    // Selected items display
  ],
);
```

### AttachmentPicker
```dart
Column(
  children: [
    // Image picker button
    // PDF picker button
    // Selected files list
    // Upload progress indicators
    // Remove buttons
  ],
);
```

---

## 🔧 Key Implementation Details

### 1. Assignment Logic
```dart
Future<void> assignHomework(HomeworkModel homework) async {
  List<String> targetStudentIds = [];
  
  switch (homework.assignmentType) {
    case HomeworkAssignmentType.singleStudent:
      targetStudentIds = homework.studentIds;
      break;
    case HomeworkAssignmentType.multipleStudents:
      targetStudentIds = homework.studentIds;
      break;
    case HomeworkAssignmentType.singleGroup:
      final students = await getStudentsByGroupId(homework.groupIds.first);
      targetStudentIds = students.map((s) => s.id).toList();
      break;
    case HomeworkAssignmentType.multipleGroups:
      for (var groupId in homework.groupIds) {
        final students = await getStudentsByGroupId(groupId);
        targetStudentIds.addAll(students.map((s) => s.id));
      }
      break;
    case HomeworkAssignmentType.entireGrade:
      final students = await getStudentsByGrade(homework.grade!);
      targetStudentIds = students.map((s) => s.id).toList();
      break;
  }
  
  // Create submission for each student
  for (var studentId in targetStudentIds) {
    await createSubmission(homework.id, studentId);
  }
  
  // Update homework statistics
  await updateHomework(homework.copyWith(
    totalAssigned: targetStudentIds.length,
    pendingCount: targetStudentIds.length,
  ));
}
```

### 2. File Upload
```dart
Future<String> uploadFile(File file, String type) async {
  final fileName = '${uuid.v4()}_${path.basename(file.path)}';
  final ref = FirebaseStorage.instance
      .ref()
      .child('homework')
      .child(type) // 'images' or 'pdfs'
      .child(fileName);
  
  final uploadTask = ref.putFile(file);
  
  uploadTask.snapshotEvents.listen((snapshot) {
    final progress = snapshot.bytesTransferred / snapshot.totalBytes;
    emit(FileUploading(progress));
  });
  
  await uploadTask;
  final url = await ref.getDownloadURL();
  
  return url;
}
```

### 3. Completion Tracking
```dart
Future<void> markAsCompleted(String submissionId) async {
  final submission = await getSubmission(submissionId);
  
  final updated = submission.copyWith(
    status: SubmissionStatus.completed,
    completedAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
  
  await updateSubmission(updated);
  
  // Update homework statistics
  final homework = await getHomeworkById(submission.homeworkId);
  await updateHomework(homework.copyWith(
    completedCount: homework.completedCount + 1,
    pendingCount: homework.pendingCount - 1,
  ));
}
```

### 4. Review System
```dart
Future<void> reviewSubmission(
  String submissionId,
  String notes,
  int score,
) async {
  final submission = await getSubmission(submissionId);
  
  final updated = submission.copyWith(
    status: SubmissionStatus.reviewed,
    reviewedAt: DateTime.now(),
    reviewNotes: notes,
    score: score,
    updatedAt: DateTime.now(),
  );
  
  await updateSubmission(updated);
}
```

---

## 📱 Screen Flows

### Teacher Flow
```
1. Homework List Screen
   ↓ Tap FAB
2. Create Homework Screen
   - Fill title, description
   - Set deadline
   - Select assignment target
   - Upload attachments
   - Tap Save
   ↓
3. Back to List (with new homework)
   ↓ Tap homework card
4. Homework Detail Screen
   - View details
   - View statistics
   - Tap "View Submissions"
   ↓
5. Submissions Screen
   - See all students
   - Filter by status
   - Tap student
   ↓
6. Review Dialog
   - Add notes
   - Assign score
   - Tap Submit
```

### Student Flow
```
1. Student Homework Screen
   - View assigned homework
   - See deadlines
   ↓ Tap homework
2. Homework Detail
   - Read description
   - View attachments
   - Tap "Mark as Completed"
   ↓
3. Confirmation Dialog
   ↓ Confirm
4. Updated Status (Green checkmark)
```

---

## 🔐 Security Rules

```javascript
// Firestore Rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Homework
    match /homework/{homeworkId} {
      allow read: if request.auth != null;
      allow create: if request.auth.uid == request.resource.data.teacherId;
      allow update, delete: if request.auth.uid == resource.data.teacherId;
    }
    
    // Submissions
    match /homework_submissions/{submissionId} {
      allow read: if request.auth.uid == resource.data.teacherId
                  || request.auth.uid == resource.data.studentId;
      allow create: if request.auth.uid == request.resource.data.teacherId;
      allow update: if request.auth.uid == resource.data.teacherId
                    || (request.auth.uid == resource.data.studentId 
                        && request.resource.data.status == 'completed');
    }
  }
}

// Storage Rules
service firebase.storage {
  match /b/{bucket}/o {
    match /homework/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null;
    }
  }
}
```

---

## ⚡ Performance Optimization

### 1. Pagination
```dart
Query query = FirebaseFirestore.instance
    .collection('homework')
    .where('teacherId', isEqualTo: teacherId)
    .orderBy('createdAt', descending: true)
    .limit(20);

// Load more
if (lastDocument != null) {
  query = query.startAfterDocument(lastDocument);
}
```

### 2. Statistics Denormalization
- Store counts in homework document
- Update via Cloud Functions (triggers)
- Avoid counting on every read

### 3. Attachment Optimization
- Compress images before upload
- Generate thumbnails for images
- Limit file sizes (images: 5MB, PDFs: 20MB)

### 4. Caching
- Cache homework list locally
- Use Isar for offline access
- Sync when online

---

## 📊 Cloud Functions (Recommended)

```javascript
// Auto-create submissions when homework is created
exports.onHomeworkCreated = functions.firestore
  .document('homework/{homeworkId}')
  .onCreate(async (snap, context) => {
    const homework = snap.data();
    const targetStudents = await getTargetStudents(homework);
    
    const batch = admin.firestore().batch();
    
    targetStudents.forEach(student => {
      const submissionRef = admin.firestore()
        .collection('homework_submissions')
        .doc();
      
      batch.set(submissionRef, {
        id: submissionRef.id,
        homeworkId: context.params.homeworkId,
        studentId: student.id,
        studentName: student.name,
        studentCode: student.code,
        teacherId: homework.teacherId,
        status: 'pending',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
    
    await batch.commit();
  });

// Update statistics when submission status changes
exports.onSubmissionUpdated = functions.firestore
  .document('homework_submissions/{submissionId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    if (before.status !== after.status) {
      const homeworkRef = admin.firestore()
        .collection('homework')
        .doc(after.homeworkId);
      
      if (after.status === 'completed') {
        await homeworkRef.update({
          completedCount: admin.firestore.FieldValue.increment(1),
          pendingCount: admin.firestore.FieldValue.increment(-1),
        });
      }
    }
  });
```

---

## 🧪 Testing Checklist

### Unit Tests
- ✅ Model serialization/deserialization
- ✅ Cubit state emissions
- ✅ Repository error handling
- ✅ Assignment logic

### Widget Tests
- ✅ HomeworkCard rendering
- ✅ Form validation
- ✅ File picker interactions

### Integration Tests
- ✅ Create homework flow
- ✅ Assignment targeting
- ✅ Submission tracking
- ✅ Review process

---

## 📦 Dependencies Required

```yaml
dependencies:
  # File handling
  file_picker: ^8.0.0+1  # For PDF selection
  image_picker: ^1.1.2   # Already installed
  
  # Optional (for better file handling)
  path_provider: ^2.1.5  # Already installed
  path: ^1.9.0
```

---

## 🎯 Quick Start (When Implementing)

### Step 1: Copy Models
Already created ✅

### Step 2: Create Data Source
```dart
// Copy template from firebase_functions_guide.md
// Implement all CRUD methods
// Add file upload methods
```

### Step 3: Create Repository
```dart
// Wrap data source with Either<Failure, T>
// Add network checking
// Handle exceptions
```

### Step 4: Create Cubit & States
```dart
// State management
// Business logic
// Error handling
```

### Step 5: Create UI Screens
```dart
// Start with list screen
// Then create screen
// Then detail screen
// Finally submissions screen
```

### Step 6: Register in DI & Routes
```dart
// injection.dart
// app_router.dart
```

### Step 7: Test End-to-End
```dart
// Create → Assign → Complete → Review
```

---

## 🎉 Summary

**Homework Module** is a comprehensive system requiring:
- **18 files** (~6,000 lines)
- **4-5 hours** for data layer
- **3-4 hours** for presentation layer
- **2-3 hours** for testing

**When fully implemented, teachers can:**
- ✅ Create homework with attachments
- ✅ Assign to various targets
- ✅ Track completion
- ✅ Review and score submissions

**Students can:**
- ✅ View assigned homework
- ✅ Download attachments
- ✅ Mark as completed
- ✅ View feedback and scores

---

**Status**: 📝 Models Ready - Implementation Guide Complete  
**Next Steps**: Follow implementation steps above  
**Estimated Completion**: 8-10 hours of focused development

---

**Created**: July 18, 2026  
**Module**: Homework Management System  
**Project**: ProfZone

---

**© 2026 ProfZone. All rights reserved.**
