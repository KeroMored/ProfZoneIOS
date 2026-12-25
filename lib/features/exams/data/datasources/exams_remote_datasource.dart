import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../models/exam_model.dart';
import '../models/exam_submission_model.dart';

abstract class ExamsRemoteDataSource {
  Future<String> createExam(ExamModel exam);
  Future<void> updateExam(ExamModel exam);
  Future<void> deleteExam(String examId);
  Future<ExamModel> getExam(String examId);
  Future<List<ExamModel>> getTeacherExams(String teacherId, {ExamStatus? status});
  Future<List<ExamModel>> getGroupExams(String groupId);
  Future<List<ExamModel>> getExamsForGroups(List<String> groupIds);
  Future<void> submitExam(ExamSubmissionModel submission);
  Future<List<ExamSubmissionModel>> getStudentSubmissions(String studentId);
  Stream<List<ExamModel>> watchTeacherExams(String teacherId);
}

class ExamsRemoteDataSourceImpl implements ExamsRemoteDataSource {
  final FirebaseFirestore firestore;

  ExamsRemoteDataSourceImpl({required this.firestore});

  @override
  Future<String> createExam(ExamModel exam) async {
    final docRef = await firestore
        .collection(FirebaseConstants.examsCollection)
        .add(exam.toFirestore());
    return docRef.id;
  }

  @override
  Future<void> updateExam(ExamModel exam) async {
    await firestore
        .collection(FirebaseConstants.examsCollection)
        .doc(exam.id)
        .update(exam.toFirestore());
  }

  @override
  Future<void> deleteExam(String examId) async {
    await firestore
        .collection(FirebaseConstants.examsCollection)
        .doc(examId)
        .delete();
  }

  @override
  Future<ExamModel> getExam(String examId) async {
    final doc = await firestore
        .collection(FirebaseConstants.examsCollection)
        .doc(examId)
        .get();

    if (!doc.exists) {
      throw Exception('Exam not found');
    }

    return ExamModel.fromFirestore(doc);
  }

  @override
  Future<List<ExamModel>> getTeacherExams(
    String teacherId, {
    ExamStatus? status,
  }) async {
    // حد أعلى للقراءة: 100 امتحان (مفيش مدرس بيقرب من الرقم ده)، بدل ما
    // القايمة تقرا كل امتحان اتعمل من الأول كل مرة.
    Query query = firestore
        .collection(FirebaseConstants.examsCollection)
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('createdAt', descending: true)
        .limit(100);

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ExamModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<List<ExamModel>> getGroupExams(String groupId) async {
    final snapshot = await firestore
        .collection(FirebaseConstants.examsCollection)
        .where('targetGroupIds', arrayContains: groupId)
        .where('status', isEqualTo: ExamStatus.published.name)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ExamModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<List<ExamModel>> getExamsForGroups(List<String> groupIds) async {
    if (groupIds.isEmpty) return [];

    // Firestore doesn't support 'array-contains-any' directly with 'where'
    // So we'll query for each group and combine results
    final Set<ExamModel> allExams = {};

    for (final groupId in groupIds) {
      final snapshot = await firestore
          .collection(FirebaseConstants.examsCollection)
          .where('targetGroupIds', arrayContains: groupId)
          .where('status', isEqualTo: ExamStatus.published.name)
          .get();

      final exams = snapshot.docs
          .map((doc) => ExamModel.fromFirestore(doc))
          .toList();

      allExams.addAll(exams);
    }

    // Sort by created date
    final sortedList = allExams.toList();
    sortedList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return sortedList;
  }

  @override
  Future<void> submitExam(ExamSubmissionModel submission) async {
    await firestore
        .collection('examSubmissions')
        .doc(submission.id)
        .set(submission.toFirestore());
  }

  @override
  Future<List<ExamSubmissionModel>> getStudentSubmissions(String studentId) async {
    final snapshot = await firestore
        .collection('examSubmissions')
        .where('studentId', isEqualTo: studentId)
        .get();

    return snapshot.docs
        .map((doc) => ExamSubmissionModel.fromFirestore(doc))
        .toList();
  }

  @override
  Stream<List<ExamModel>> watchTeacherExams(String teacherId) {
    return firestore
        .collection(FirebaseConstants.examsCollection)
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ExamModel.fromFirestore(doc))
            .toList());
  }
}
