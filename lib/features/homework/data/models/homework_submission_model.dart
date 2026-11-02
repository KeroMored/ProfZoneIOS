import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum SubmissionStatus { pending, completed, reviewed }

class HomeworkSubmissionModel extends Equatable {
  final String id;
  final String homeworkId;
  final String studentId;
  final String studentName;
  final String studentCode;
  final String teacherId;
  final SubmissionStatus status;
  final DateTime? completedAt;
  final DateTime? reviewedAt;
  final String? reviewNotes;
  final int? score;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HomeworkSubmissionModel({
    required this.id,
    required this.homeworkId,
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.teacherId,
    this.status = SubmissionStatus.pending,
    this.completedAt,
    this.reviewedAt,
    this.reviewNotes,
    this.score,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        homeworkId,
        studentId,
        status,
        completedAt,
        reviewedAt,
        score,
        createdAt,
        updatedAt,
      ];

  HomeworkSubmissionModel copyWith({
    String? id,
    String? homeworkId,
    String? studentId,
    String? studentName,
    String? studentCode,
    String? teacherId,
    SubmissionStatus? status,
    DateTime? completedAt,
    DateTime? reviewedAt,
    String? reviewNotes,
    int? score,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HomeworkSubmissionModel(
      id: id ?? this.id,
      homeworkId: homeworkId ?? this.homeworkId,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentCode: studentCode ?? this.studentCode,
      teacherId: teacherId ?? this.teacherId,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      score: score ?? this.score,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'homeworkId': homeworkId,
      'studentId': studentId,
      'studentName': studentName,
      'studentCode': studentCode,
      'teacherId': teacherId,
      'status': status.name,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewNotes': reviewNotes,
      'score': score,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory HomeworkSubmissionModel.fromJson(Map<String, dynamic> json) {
    return HomeworkSubmissionModel(
      id: json['id'] as String,
      homeworkId: json['homeworkId'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      studentCode: json['studentCode'] as String,
      teacherId: json['teacherId'] as String,
      status: SubmissionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => SubmissionStatus.pending,
      ),
      completedAt: json['completedAt'] != null
          ? (json['completedAt'] as Timestamp).toDate()
          : null,
      reviewedAt: json['reviewedAt'] != null
          ? (json['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewNotes: json['reviewNotes'] as String?,
      score: json['score'] as int?,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
    );
  }
}
