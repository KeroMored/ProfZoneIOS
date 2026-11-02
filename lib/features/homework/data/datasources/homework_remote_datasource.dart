import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as path;

import '../../../../core/errors/exceptions.dart';
import '../models/homework_model.dart';
import '../models/homework_submission_model.dart';

abstract class HomeworkRemoteDataSource {
  // CRUD Operations
  Future<HomeworkModel> createHomework(HomeworkModel homework);
  Future<List<HomeworkModel>> getHomework(String teacherId, {int limit = 20, DocumentSnapshot? startAfter});
  Future<HomeworkModel> getHomeworkById(String id);
  Future<void> updateHomework(HomeworkModel homework);
  Future<void> deleteHomework(String id);
  Future<void> archiveHomework(String id);
  
  // Submissions
  Future<void> createSubmissions(String homeworkId, List<String> studentIds);
  Future<List<HomeworkSubmissionModel>> getSubmissions(String homeworkId);
  Future<HomeworkSubmissionModel> getSubmissionById(String id);
  Future<void> updateSubmission(HomeworkSubmissionModel submission);
  Future<void> markAsCompleted(String submissionId);
  Future<void> reviewSubmission(String submissionId, String notes, int score);
  
  // Queries
  Future<List<HomeworkModel>> getStudentHomework(String teacherId, String studentId);
  Future<List<HomeworkModel>> getHomeworkByGroup(String teacherId, String groupId);
  Future<List<HomeworkModel>> getHomeworkByGrade(String teacherId, int grade);
  
  // File Upload
  Future<String> uploadImage(File file);
  Future<String> uploadPDF(File file);
}

class HomeworkRemoteDataSourceImpl implements HomeworkRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  final Uuid uuid;

  HomeworkRemoteDataSourceImpl({
    required this.firestore,
    required this.storage,
    required this.uuid,
  });

  @override
  Future<HomeworkModel> createHomework(HomeworkModel homework) async {
    try {
      await firestore.collection('homework').doc(homework.id).set(homework.toJson());
      return homework;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<HomeworkModel>> getHomework(
    String teacherId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = firestore
          .collection('homework')
          .where('teacherId', isEqualTo: teacherId)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) => HomeworkModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<HomeworkModel> getHomeworkById(String id) async {
    try {
      final doc = await firestore.collection('homework').doc(id).get();
      if (!doc.exists) {
        throw ServerException('Homework not found');
      }
      return HomeworkModel.fromJson(doc.data()!);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> updateHomework(HomeworkModel homework) async {
    try {
      await firestore.collection('homework').doc(homework.id).update(homework.toJson());
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> deleteHomework(String id) async {
    try {
      await firestore.collection('homework').doc(id).delete();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> archiveHomework(String id) async {
    try {
      await firestore.collection('homework').doc(id).update({
        'status': HomeworkStatus.archived.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> createSubmissions(String homeworkId, List<String> studentIds) async {
    try {
      final batch = firestore.batch();
      
      for (var studentId in studentIds) {
        final submissionId = uuid.v4();
        final submission = HomeworkSubmissionModel(
          id: submissionId,
          homeworkId: homeworkId,
          studentId: studentId,
          studentName: '', // Will be filled by caller
          studentCode: '', // Will be filled by caller
          teacherId: '', // Will be filled by caller
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        batch.set(
          firestore.collection('homework_submissions').doc(submissionId),
          submission.toJson(),
        );
      }
      
      await batch.commit();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<HomeworkSubmissionModel>> getSubmissions(String homeworkId) async {
    try {
      final snapshot = await firestore
          .collection('homework_submissions')
          .where('homeworkId', isEqualTo: homeworkId)
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) => HomeworkSubmissionModel.fromJson(doc.data())).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<HomeworkSubmissionModel> getSubmissionById(String id) async {
    try {
      final doc = await firestore.collection('homework_submissions').doc(id).get();
      if (!doc.exists) {
        throw ServerException('Submission not found');
      }
      return HomeworkSubmissionModel.fromJson(doc.data()!);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> updateSubmission(HomeworkSubmissionModel submission) async {
    try {
      await firestore.collection('homework_submissions').doc(submission.id).update(submission.toJson());
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> markAsCompleted(String submissionId) async {
    try {
      await firestore.collection('homework_submissions').doc(submissionId).update({
        'status': SubmissionStatus.completed.name,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> reviewSubmission(String submissionId, String notes, int score) async {
    try {
      await firestore.collection('homework_submissions').doc(submissionId).update({
        'status': SubmissionStatus.reviewed.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewNotes': notes,
        'score': score,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<HomeworkModel>> getStudentHomework(String teacherId, String studentId) async {
    try {
      final snapshot = await firestore
          .collection('homework')
          .where('teacherId', isEqualTo: teacherId)
          .where('studentIds', arrayContains: studentId)
          .orderBy('deadline', descending: false)
          .get();
      
      return snapshot.docs.map((doc) => HomeworkModel.fromJson(doc.data())).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<HomeworkModel>> getHomeworkByGroup(String teacherId, String groupId) async {
    try {
      final snapshot = await firestore
          .collection('homework')
          .where('teacherId', isEqualTo: teacherId)
          .where('groupIds', arrayContains: groupId)
          .orderBy('deadline', descending: false)
          .get();
      
      return snapshot.docs.map((doc) => HomeworkModel.fromJson(doc.data())).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<HomeworkModel>> getHomeworkByGrade(String teacherId, int grade) async {
    try {
      final snapshot = await firestore
          .collection('homework')
          .where('teacherId', isEqualTo: teacherId)
          .where('grade', isEqualTo: grade)
          .orderBy('deadline', descending: false)
          .get();
      
      return snapshot.docs.map((doc) => HomeworkModel.fromJson(doc.data())).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<String> uploadImage(File file) async {
    try {
      final fileName = '${uuid.v4()}_${path.basename(file.path)}';
      final ref = storage.ref().child('homework/images/$fileName');
      
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<String> uploadPDF(File file) async {
    try {
      final fileName = '${uuid.v4()}_${path.basename(file.path)}';
      final ref = storage.ref().child('homework/pdfs/$fileName');
      
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}
