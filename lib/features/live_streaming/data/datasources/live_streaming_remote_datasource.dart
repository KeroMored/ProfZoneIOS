import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/live_session_model.dart';
import '../models/live_attendance_model.dart';

abstract class LiveStreamingRemoteDataSource {
  /// Create a new live session
  Future<String> createLiveSession({
    required String title,
    String? description,
    DateTime? scheduledAt,
    List<String> groupIds = const [],
  });

  /// Get all live sessions for a teacher
  Stream<List<LiveSessionModel>> getTeacherLiveSessions(String teacherId);

  /// Get all live sessions for a student (from their teachers)
  Stream<List<LiveSessionModel>> getStudentLiveSessions(String studentId);

  /// Get a single live session
  Stream<LiveSessionModel> getLiveSession(String liveId);

  /// Start a live session
  Future<void> startLiveSession(String liveId);

  /// End a live session
  Future<void> endLiveSession(String liveId);
  Future<void> deleteLiveSession(String liveId);

  /// Get LiveKit token
  Future<Map<String, dynamic>> getLiveKitToken({
    required String roomName,
    required String role,
  });

  /// Raise hand
  Future<void> raiseHand(String liveId, {String? studentName});

  /// Lower hand
  Future<void> lowerHand(String liveId);

  /// Grant mic permission to student
  Future<void> grantMic(String roomName, String studentUid);

  /// Revoke mic permission from student
  Future<void> revokeMic(String roomName, String studentUid);

  /// Get attendance for a live session
  Future<List<LiveAttendanceModel>> getLiveAttendance(String liveId);
}

class LiveStreamingRemoteDataSourceImpl
    implements LiveStreamingRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseFunctions functions;
  final FirebaseAuth auth;

  LiveStreamingRemoteDataSourceImpl({
    required this.firestore,
    required this.functions,
    required this.auth,
  });

  @override
  Future<String> createLiveSession({
    required String title,
    String? description,
    DateTime? scheduledAt,
    List<String> groupIds = const [],
  }) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get teacher info
    final teacherDoc = await firestore.collection('users').doc(user.uid).get();
    final teacherName = teacherDoc.data()?['name'] ?? 'Unknown';

    final now = DateTime.now();
    final roomName = 'live_${user.uid}_${now.millisecondsSinceEpoch}';

    final docRef = await firestore.collection('lives').add({
      'teacherId': user.uid,
      'teacherName': teacherName,
      'title': title,
      'description': description,
      'scheduledAt':
          scheduledAt != null ? Timestamp.fromDate(scheduledAt) : null,
      'status': 'scheduled',
      'roomName': roomName,
      'groupIds': groupIds,
      'raisedHands': [],
      'micPermissions': {},
      'viewerCount': 0,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    return docRef.id;
  }

  @override
  Stream<List<LiveSessionModel>> getTeacherLiveSessions(String teacherId) {
    return firestore
        .collection('lives')
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LiveSessionModel.fromFirestore(doc))
            .toList());
  }

  @override
  Stream<List<LiveSessionModel>> getStudentLiveSessions(
      String studentId) async* {
    try {
      // First, get all groups this student belongs to using teacher_student_links
      final linksSnapshot = await firestore
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .get();

      final studentGroupIds = linksSnapshot.docs
          .map((doc) => doc.data()['groupId'] as String?)
          .where((groupId) => groupId != null && groupId.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList();

      if (studentGroupIds.isEmpty) {
        yield [];
        return;
      }

      // Get live sessions that include any of the student's groups
      // Note: Firestore 'array-contains-any' is limited to 10 items
      // Split into batches if needed
      if (studentGroupIds.length <= 10) {
        yield* firestore
            .collection('lives')
            .where('groupIds', arrayContainsAny: studentGroupIds)
            .where('status', whereIn: ['scheduled', 'live'])
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => LiveSessionModel.fromFirestore(doc))
                .toList());
      } else {
        // If student has more than 10 groups, query in batches
        yield* firestore
            .collection('lives')
            .where('groupIds',
                arrayContainsAny: studentGroupIds.take(10).toList())
            .where('status', whereIn: ['scheduled', 'live'])
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => LiveSessionModel.fromFirestore(doc))
                .toList());
      }
    } catch (e) {
      print('❌ Error in getStudentLiveSessions: $e');
      yield [];
    }
  }

  @override
  Stream<LiveSessionModel> getLiveSession(String liveId) {
    return firestore
        .collection('lives')
        .doc(liveId)
        .snapshots()
        .map((doc) => LiveSessionModel.fromFirestore(doc));
  }

  @override
  Future<void> startLiveSession(String liveId) async {
    await firestore.collection('lives').doc(liveId).update({
      'status': 'live',
      'startedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> endLiveSession(String liveId) async {
    await firestore.collection('lives').doc(liveId).update({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// حذف نهائي للايف (صاحب اللايف بس — القواعد بتتحقق من teacherId).
  /// الـ subcollections مش بتتحذف مع المستند، فبنحذفها الأول بالجملة.
  @override
  Future<void> deleteLiveSession(String liveId) async {
    final liveRef = firestore.collection('lives').doc(liveId);

    for (final sub in ['attendance', 'hand_names']) {
      while (true) {
        final chunk = await liveRef.collection(sub).limit(400).get();
        if (chunk.docs.isEmpty) break;
        final batch = firestore.batch();
        for (final doc in chunk.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        if (chunk.docs.length < 400) break;
      }
    }

    await liveRef.delete();
  }

  @override
  Future<Map<String, dynamic>> getLiveKitToken({
    required String roomName,
    required String role,
  }) async {
    final callable = functions.httpsCallable('createLiveToken');
    final result = await callable.call({
      'roomName': roomName,
      'role': role,
    });

    return Map<String, dynamic>.from(result.data);
  }

  @override
  Future<void> raiseHand(String liveId, {String? studentName}) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await firestore.collection('lives').doc(liveId).update({
      'raisedHands': FieldValue.arrayUnion([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // بنسجّل اسم الطالب جنب الإيد عشان المدرس يشوفه من غير أي lookup.
    // لو فشل مش بنوقف رفع اليد.
    final name = (studentName ?? '').trim();
    if (name.isNotEmpty) {
      try {
        await firestore
            .collection('lives')
            .doc(liveId)
            .collection('hand_names')
            .doc(user.uid)
            .set({
          'name': name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        print('⚠️ Could not save raised-hand name: $e');
      }
    }
  }

  @override
  Future<void> lowerHand(String liveId) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await firestore.collection('lives').doc(liveId).update({
      'raisedHands': FieldValue.arrayRemove([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      await firestore
          .collection('lives')
          .doc(liveId)
          .collection('hand_names')
          .doc(user.uid)
          .delete();
    } catch (e) {
      print('⚠️ Could not delete raised-hand name: $e');
    }
  }

  @override
  Future<void> grantMic(String roomName, String studentUid) async {
    final callable = functions.httpsCallable('grantMic');
    await callable.call({
      'roomName': roomName,
      'studentUid': studentUid,
    });
  }

  @override
  Future<void> revokeMic(String roomName, String studentUid) async {
    final callable = functions.httpsCallable('revokeMic');
    await callable.call({
      'roomName': roomName,
      'studentUid': studentUid,
    });
  }

  @override
  Future<List<LiveAttendanceModel>> getLiveAttendance(String liveId) async {
    final snapshot = await firestore
        .collection('lives')
        .doc(liveId)
        .collection('attendance')
        .get();

    return snapshot.docs
        .map((doc) => LiveAttendanceModel.fromFirestore(liveId, doc))
        .toList();
  }
}
