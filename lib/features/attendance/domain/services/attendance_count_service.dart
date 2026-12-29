import 'package:cloud_firestore/cloud_firestore.dart';

/// بيمسك عدّاد الحضور على مستند الحصة نفسه (`attendance_sessions/{id}`).
///
/// القاعدة: العدّاد بيتكتب **وقت الكتابة** بس، مش وقت القراءة.
///
/// - [syncRecords]: بيكتب سجلات الحضور وبيزوّد العدّاد بعدد السجلات الجديدة
///   بس، جوه transaction. السجل اللي بيتزامن تاني مابيزوّدش الرقم، فالمزامنة
///   المتكررة مابتضاعفش العدد.
/// - [repairSession]: بيحسب العدّاد من السجلات الحقيقية ويكتبه. بيتنادى مرة
///   واحدة للحصص القديمة اللي ملهاش عدّاد، أو لما نلاقي رقم مخزّن مختلف عن
///   السجلات اللي على الشاشة.
class AttendanceCountService {
  final FirebaseFirestore _firestore;

  AttendanceCountService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// بيكتب سجلات الحضور ويحدّث عدّاد الحصة في transaction واحدة.
  ///
  /// لو مستند الحصة مش موجود أو لسه ملهوش عدّاد (بيانات قديمة)، بيتحسب من
  /// السجلات الحقيقية مرة واحدة وبعدها بيفضل بيتحدّث بالزيادة.
  Future<int> syncRecords({
    required String sessionId,
    required Map<String, dynamic> sessionSeed,
    required Map<String, Map<String, dynamic>> records,
  }) async {
    if (records.isEmpty) return 0;

    final sessionRef =
        _firestore.collection('attendance_sessions').doc(sessionId);

    // الحصة القديمة اللي ملهاش عدّاد: بنحسبه مرة واحدة من السجلات.
    final sessionSnapshot = await sessionRef.get();
    final hasCounter = sessionSnapshot.exists &&
        sessionSnapshot.data()?['attendanceCount'] != null;

    if (!hasCounter) {
      return repairSession(sessionId: sessionId, sessionSeed: sessionSeed);
    }

    final recordRefs = records.keys
        .map((id) => _firestore.collection('attendance_records').doc(id))
        .toList();

    return _firestore.runTransaction<int>((transaction) async {
      final session = await transaction.get(sessionRef);

      final existingIds = <String>{};
      for (final ref in recordRefs) {
        final snapshot = await transaction.get(ref);
        if (snapshot.exists) existingIds.add(ref.id);
      }

      var added = 0;
      var addedPresent = 0;

      records.forEach((id, data) {
        transaction.set(
          _firestore.collection('attendance_records').doc(id),
          data,
        );
        if (!existingIds.contains(id)) {
          added++;
          if (((data['status'] as String?) ?? 'present') == 'present') {
            addedPresent++;
          }
        }
      });

      final current = (session.data()?['attendanceCount'] as int?) ?? 0;

      transaction.update(sessionRef, {
        if (added > 0) 'attendanceCount': current + added,
        if (added > 0) 'presentCount': FieldValue.increment(addedPresent),
        if (added > 0) 'totalSynced': FieldValue.increment(added),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastSyncedAt': FieldValue.serverTimestamp(),
      });

      return current + added;
    });
  }

  /// بيحسب عدّاد الحصة من سجلاتها الحقيقية ويكتبه.
  ///
  /// لو مستند الحصة مش موجود و[sessionSeed] اتبعت، بيتعمل بالعدّاد الصح.
  /// بيرجّع العدد النهائي.
  Future<int> repairSession({
    required String sessionId,
    Map<String, dynamic>? sessionSeed,
  }) async {
    final sessionRef =
        _firestore.collection('attendance_sessions').doc(sessionId);
    final recordsSnapshot = await _firestore
        .collection('attendance_records')
        .where('sessionId', isEqualTo: sessionId)
        .get();

    final total = recordsSnapshot.docs.length;
    var present = 0;
    var absent = 0;
    var late = 0;
    var excused = 0;

    for (final doc in recordsSnapshot.docs) {
      switch ((doc.data()['status'] as String?) ?? 'present') {
        case 'absent':
          absent++;
        case 'late':
          late++;
        case 'excused':
          excused++;
        default:
          present++;
      }
    }

    return _firestore.runTransaction<int>((transaction) async {
      final sessionSnapshot = await transaction.get(sessionRef);

      if (!sessionSnapshot.exists) {
        if (sessionSeed == null) return total;
        transaction.set(sessionRef, {
          ...sessionSeed,
          'attendanceCount': total,
          'totalStudents': (sessionSeed['totalStudents'] as int?) ?? total,
          'presentCount': present,
          'absentCount': absent,
          'lateCount': late,
          'excusedCount': excused,
          'totalSynced': total,
          'updatedAt': FieldValue.serverTimestamp(),
          'lastSyncedAt': FieldValue.serverTimestamp(),
        });
        return total;
      }

      transaction.update(sessionRef, {
        'attendanceCount': total,
        'presentCount': present,
        'absentCount': absent,
        'lateCount': late,
        'excusedCount': excused,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return total;
    });
  }
}
