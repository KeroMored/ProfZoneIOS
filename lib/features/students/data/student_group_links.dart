import 'package:cloud_firestore/cloud_firestore.dart';

import '../../groups/data/models/group_model.dart';

/// بتحفظ مجموعات طالب واحد للمدرس ده.
///
/// القاعدة: رابط واحد لكل (مدرس + طالب + مجموعة). لو الطالب اتحدد له أكتر
/// من مجموعة بيبقى له أكتر من رابط، ولو من غير مجموعة بيبقى له رابط واحد
/// من غير groupId خالص — مش سلسلة فاضية — عشان مايظهرش كمجموعة من غير اسم.
///
/// أي رابط قديم مش في الاختيار الجديد بيتوقف (isActive=false)، فلو الطالب
/// كان له رابط «من غير مجموعة» واتحط في مجموعة، الرابط الفاضي بيتشال من
/// القايمة بدل ما يفضل جنب المجموعة الحقيقية.
Future<void> saveStudentGroups({
  required String teacherId,
  required String studentId,
  required String studentName,
  required String studentPhone,
  required String studentGrade,
  String studentCode = '',
  required List<GroupModel> groups,
}) async {
  final firestore = FirebaseFirestore.instance;

  final linksSnapshot = await firestore
      .collection('teacher_student_links')
      .where('teacherId', isEqualTo: teacherId)
      .where('studentId', isEqualTo: studentId)
      .get();

  final wantedGroupIds = groups.map((group) => group.id).toSet();
  final batch = firestore.batch();
  final groupDelta = <String, int>{};
  final keptGroupIds = <String>{};

  var hasActivePlainLink = false;

  for (final doc in linksSnapshot.docs) {
    final data = doc.data();
    final isActive = data['isActive'] as bool? ?? true;
    final groupId = (data['groupId'] as String? ?? '').trim();

    if (!isActive) continue;

    if (groupId.isEmpty) {
      hasActivePlainLink = true;
    }

    final keep = groupId.isNotEmpty &&
        wantedGroupIds.contains(groupId) &&
        !keptGroupIds.contains(groupId);

    if (keep) {
      keptGroupIds.add(groupId);
      batch.update(doc.reference, {
        'studentName': studentName,
        'studentPhone': studentPhone,
        'studentGrade': studentGrade,
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      continue;
    }

    // مش مطلوب دلوقتي (مجموعة اتشالت، أو رابط بدون مجموعة بعد ما بقى
    // للطالب مجموعات) → بنوقفه بدل ما نسيبه مكرر.
    batch.update(doc.reference, {
      'isActive': false,
      'unlinkedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (groupId.isNotEmpty) {
      groupDelta[groupId] = (groupDelta[groupId] ?? 0) - 1;
    } else {
      hasActivePlainLink = false;
    }
  }

  Map<String, dynamic> linkData({String? groupId, String? groupName}) {
    return {
      'teacherId': teacherId,
      'studentId': studentId,
      'linkedAt': FieldValue.serverTimestamp(),
      'isActive': true,
      'studentName': studentName,
      'studentPhone': studentPhone,
      'studentGrade': studentGrade,
      if (studentCode.isNotEmpty) 'studentCode': studentCode,
      'teacherName': '',
      'subject': '',
      'totalSessions': 0,
      'presentCount': 0,
      'absentCount': 0,
      'lateCount': 0,
      'excusedCount': 0,
      'attendanceRate': 0.0,
      'totalHomework': 0,
      'completedHomework': 0,
      'pendingHomework': 0,
      'overdueHomework': 0,
      'totalPaid': 0.0,
      'pendingPayments': 0.0,
      'totalAmount': 0.0,
      'updatedAt': FieldValue.serverTimestamp(),
      if (groupId != null && groupId.isNotEmpty) 'groupId': groupId,
      if (groupName != null && groupName.isNotEmpty) 'groupName': groupName,
    };
  }

  if (groups.isEmpty) {
    if (!hasActivePlainLink) {
      final ref = firestore
          .collection('teacher_student_links')
          .doc('${teacherId}_$studentId');
      batch.set(ref, linkData());
    }
  } else {
    for (final group in groups) {
      if (keptGroupIds.contains(group.id)) continue;
      final ref = firestore
          .collection('teacher_student_links')
          .doc('${teacherId}_${studentId}_${group.id}');
      batch.set(ref, linkData(groupId: group.id, groupName: group.name));
      groupDelta[group.id] = (groupDelta[group.id] ?? 0) + 1;
    }
  }

  await batch.commit();

  // عدّاد الطلاب في المجموعات
  for (final entry in groupDelta.entries) {
    if (entry.value == 0) continue;
    try {
      await firestore.collection('groups').doc(entry.key).update({
        'studentCount': FieldValue.increment(entry.value),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // المجموعة ممكن تكون اتشالت — مش مشكلة
    }
  }
}

/// بترجّع مجموعات الطالب الحالية عند المدرس ده (روابط نشطة بس).
Future<List<GroupModel>> loadStudentGroups({
  required String teacherId,
  required String studentId,
}) async {
  final firestore = FirebaseFirestore.instance;
  final links = await firestore
      .collection('teacher_student_links')
      .where('teacherId', isEqualTo: teacherId)
      .where('studentId', isEqualTo: studentId)
      .get();

  final groupIds = <String>{};
  for (final doc in links.docs) {
    final data = doc.data();
    if ((data['isActive'] as bool? ?? true) == false) continue;
    final groupId = (data['groupId'] as String? ?? '').trim();
    if (groupId.isNotEmpty) groupIds.add(groupId);
  }

  if (groupIds.isEmpty) return const [];

  final groups = <GroupModel>[];
  for (final groupId in groupIds) {
    try {
      final doc = await firestore.collection('groups').doc(groupId).get();
      if (doc.exists) groups.add(GroupModel.fromFirestore(doc));
    } catch (_) {}
  }
  return groups;
}
