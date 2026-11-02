import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for managing Firestore counter documents
/// Provides atomic increment/decrement operations without reading documents
class CounterService {
  final FirebaseFirestore firestore;

  CounterService({required this.firestore});

  // ==================== TEACHER STATS ====================

  Future<void> incrementTeacherStudents(String teacherId, int delta) async {
    await firestore.collection('teacher_stats').doc(teacherId).set({
      'totalStudents': FieldValue.increment(delta),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> incrementTeacherGroups(String teacherId, int delta) async {
    await firestore.collection('teacher_stats').doc(teacherId).set({
      'totalGroups': FieldValue.increment(delta),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> incrementTeacherSessions(String teacherId, int delta) async {
    await firestore.collection('teacher_stats').doc(teacherId).set({
      'totalSessions': FieldValue.increment(delta),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getTeacherStats(String teacherId) async {
    final doc = await firestore.collection('teacher_stats').doc(teacherId).get();
    return doc.data();
  }

  // ==================== STUDENT STATS ====================

  Future<void> updateStudentAttendanceStats({
    required String teacherId,
    required String studentId,
    required String status,
    bool isIncrement = true,
  }) async {
    final docId = '${teacherId}_$studentId';
    final delta = isIncrement ? 1 : -1;

    final updates = <String, dynamic>{
      'totalSessions': FieldValue.increment(delta),
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    switch (status.toLowerCase()) {
      case 'present':
        updates['presentCount'] = FieldValue.increment(delta);
        break;
      case 'absent':
        updates['absentCount'] = FieldValue.increment(delta);
        break;
      case 'late':
        updates['lateCount'] = FieldValue.increment(delta);
        break;
      case 'excused':
        updates['excusedCount'] = FieldValue.increment(delta);
        break;
    }

    await firestore.collection('student_stats').doc(docId).set(
          updates,
          SetOptions(merge: true),
        );
  }

  Future<Map<String, dynamic>?> getStudentStats({
    required String teacherId,
    required String studentId,
  }) async {
    final docId = '${teacherId}_$studentId';
    final doc = await firestore.collection('student_stats').doc(docId).get();

    if (!doc.exists || doc.data() == null) {
      return {
        'totalSessions': 0,
        'presentCount': 0,
        'absentCount': 0,
        'lateCount': 0,
        'excusedCount': 0,
        'attendanceRate': 0.0,
      };
    }

    final data = doc.data()!;
    final total = data['totalSessions'] as int? ?? 0;
    final present = data['presentCount'] as int? ?? 0;
    final late = data['lateCount'] as int? ?? 0;

    final rate = total > 0 ? ((present + late) / total) * 100 : 0.0;

    return {
      ...data,
      'attendanceRate': rate,
    };
  }

  // ==================== GROUP STATS ====================

  Future<void> updateGroupStats({
    required String groupId,
    int? studentsDelta,
    int? sessionsDelta,
  }) async {
    final updates = <String, dynamic>{
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    if (studentsDelta != null) {
      updates['totalStudents'] = FieldValue.increment(studentsDelta);
    }

    if (sessionsDelta != null) {
      updates['totalSessions'] = FieldValue.increment(sessionsDelta);
    }

    await firestore.collection('group_stats').doc(groupId).set(
          updates,
          SetOptions(merge: true),
        );
  }

  Future<Map<String, dynamic>?> getGroupStats(String groupId) async {
    final doc = await firestore.collection('group_stats').doc(groupId).get();
    return doc.data();
  }

  // ==================== SESSION COUNTERS ====================

  Future<void> updateSessionCounters({
    required String sessionId,
    int? totalStudentsDelta,
    int? presentDelta,
    int? absentDelta,
    int? lateDelta,
    int? excusedDelta,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (totalStudentsDelta != null) {
      updates['totalStudents'] = FieldValue.increment(totalStudentsDelta);
    }
    if (presentDelta != null) {
      updates['presentCount'] = FieldValue.increment(presentDelta);
    }
    if (absentDelta != null) {
      updates['absentCount'] = FieldValue.increment(absentDelta);
    }
    if (lateDelta != null) {
      updates['lateCount'] = FieldValue.increment(lateDelta);
    }
    if (excusedDelta != null) {
      updates['excusedCount'] = FieldValue.increment(excusedDelta);
    }

    await firestore.collection('attendance_sessions').doc(sessionId).update(updates);
  }

  // ==================== PAYMENT STATS ====================

  Future<void> updatePaymentStats({
    required String teacherId,
    required String studentId,
    required double amount,
    required bool isPaid,
    bool isIncrement = true,
  }) async {
    final docId = '${teacherId}_$studentId';
    final delta = isIncrement ? amount : -amount;

    final updates = <String, dynamic>{
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    if (isPaid) {
      updates['totalPaid'] = FieldValue.increment(delta);
    } else {
      updates['pendingPayments'] = FieldValue.increment(delta);
      updates['totalAmount'] = FieldValue.increment(delta);
    }

    await firestore.collection('student_stats').doc(docId).set(
          updates,
          SetOptions(merge: true),
        );
  }

  // ==================== DAILY ANALYTICS ====================

  Future<void> recordDailyActivity({
    required String teacherId,
    required DateTime date,
    int? sessionsCount,
    int? attendanceMarked,
    int? paymentsReceived,
    double? revenueCollected,
  }) async {
    final dateStr = date.toIso8601String().split('T')[0]; // YYYY-MM-DD
    final docId = '${teacherId}_$dateStr';

    final updates = <String, dynamic>{
      'date': Timestamp.fromDate(date),
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    if (sessionsCount != null) {
      updates['sessionsCount'] = FieldValue.increment(sessionsCount);
    }
    if (attendanceMarked != null) {
      updates['attendanceMarked'] = FieldValue.increment(attendanceMarked);
    }
    if (paymentsReceived != null) {
      updates['paymentsReceived'] = FieldValue.increment(paymentsReceived);
    }
    if (revenueCollected != null) {
      updates['revenueCollected'] = FieldValue.increment(revenueCollected);
    }

    await firestore.collection('daily_analytics').doc(docId).set(
          updates,
          SetOptions(merge: true),
        );
  }

  Future<List<Map<String, dynamic>>> getDailyAnalytics({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startStr = startDate.toIso8601String().split('T')[0];
    final endStr = endDate.toIso8601String().split('T')[0];

    final snapshot = await firestore
        .collection('daily_analytics')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: '${teacherId}_$startStr')
        .where(FieldPath.documentId, isLessThanOrEqualTo: '${teacherId}_$endStr')
        .orderBy(FieldPath.documentId)
        .get();

    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  // ==================== RECALCULATION (Maintenance) ====================

  /// Recalculate student stats from scratch (use sparingly)
  Future<void> recalculateStudentStats({
    required String teacherId,
    required String studentId,
  }) async {
    // Read all records for this student
    final records = await firestore
        .collection('attendance_records')
        .where('teacherId', isEqualTo: teacherId)
        .where('studentId', isEqualTo: studentId)
        .get();

    int totalSessions = records.docs.length;
    int presentCount = 0;
    int absentCount = 0;
    int lateCount = 0;
    int excusedCount = 0;

    for (final doc in records.docs) {
      final status = doc.data()['status'] as String;
      switch (status.toLowerCase()) {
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
    }

    final rate = totalSessions > 0 ? ((presentCount + lateCount) / totalSessions) * 100 : 0.0;

    // Overwrite counter document
    final docId = '${teacherId}_$studentId';
    await firestore.collection('student_stats').doc(docId).set({
      'totalSessions': totalSessions,
      'presentCount': presentCount,
      'absentCount': absentCount,
      'lateCount': lateCount,
      'excusedCount': excusedCount,
      'attendanceRate': rate,
      'lastRecalculated': FieldValue.serverTimestamp(),
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }
}
