import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class ExamSubmissionModel {
  final String id;
  final String examId;
  final String studentId;
  final String studentName;
  final Map<String, int> answers; // questionId -> selectedOptionIndex
  final double score;
  final int totalQuestions;
  final DateTime submittedAt;
  final Duration timeTaken;

  ExamSubmissionModel({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.studentName,
    required this.answers,
    required this.score,
    required this.totalQuestions,
    required this.submittedAt,
    required this.timeTaken,
  });

  factory ExamSubmissionModel.create({
    required String examId,
    required String studentId,
    required String studentName,
    required Map<String, int> answers,
    required double score,
    required int totalQuestions,
    required Duration timeTaken,
  }) {
    return ExamSubmissionModel(
      id: const Uuid().v4(),
      examId: examId,
      studentId: studentId,
      studentName: studentName,
      answers: answers,
      score: score,
      totalQuestions: totalQuestions,
      submittedAt: DateTime.now(),
      timeTaken: timeTaken,
    );
  }

  factory ExamSubmissionModel.fromJson(Map<String, dynamic> json) {
    return ExamSubmissionModel(
      id: json['id'] as String,
      examId: json['examId'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      answers: Map<String, int>.from(json['answers'] as Map),
      score: (json['score'] as num).toDouble(),
      totalQuestions: json['totalQuestions'] as int,
      submittedAt: (json['submittedAt'] as Timestamp).toDate(),
      timeTaken: Duration(seconds: json['timeTakenSeconds'] as int),
    );
  }

  factory ExamSubmissionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExamSubmissionModel.fromJson({...data, 'id': doc.id});
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'examId': examId,
      'studentId': studentId,
      'studentName': studentName,
      'answers': answers,
      'score': score,
      'totalQuestions': totalQuestions,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'timeTakenSeconds': timeTaken.inSeconds,
    };
  }

  Map<String, dynamic> toFirestore() => toJson();

  double get percentage => (score / totalQuestions) * 100;
  
  bool get isPassed => percentage >= 50; // يمكن تخصيصه حسب الحاجة
}
