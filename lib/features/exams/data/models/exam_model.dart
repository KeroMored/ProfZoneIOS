import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import 'exam_question_model.dart';

enum ExamStatus {
  draft, // مسودة
  published, // منشور
  archived, // مؤرشف
}

class ExamModel {
  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final List<String> targetGroupIds; // المجموعات المستهدفة
  final List<String> targetGroupNames; // denormalized for display
  
  // Scheduling (optional)
  final bool hasSchedule;
  final DateTime? startTime;
  final DateTime? endTime;
  final DateTime? examDate;
  
  // Questions
  final List<ExamQuestionModel> questions;
  
  // Metadata
  final ExamStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int totalQuestions;
  
  // Statistics (will be calculated)
  final int totalSubmissions;
  final double averageScore;

  ExamModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.targetGroupIds,
    required this.targetGroupNames,
    required this.hasSchedule,
    this.startTime,
    this.endTime,
    this.examDate,
    required this.questions,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.totalQuestions,
    this.totalSubmissions = 0,
    this.averageScore = 0.0,
  });

  factory ExamModel.create({
    required String teacherId,
    required String teacherName,
    required String title,
    required List<String> targetGroupIds,
    required List<String> targetGroupNames,
    required bool hasSchedule,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? examDate,
    List<ExamQuestionModel>? questions,
    ExamStatus status = ExamStatus.draft,
  }) {
    final now = DateTime.now();
    return ExamModel(
      id: const Uuid().v4(),
      teacherId: teacherId,
      teacherName: teacherName,
      title: title,
      targetGroupIds: targetGroupIds,
      targetGroupNames: targetGroupNames,
      hasSchedule: hasSchedule,
      startTime: startTime,
      endTime: endTime,
      examDate: examDate,
      questions: questions ?? [],
      status: status,
      createdAt: now,
      updatedAt: now,
      totalQuestions: questions?.length ?? 0,
    );
  }

  factory ExamModel.fromJson(Map<String, dynamic> json) {
    return ExamModel(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      teacherName: json['teacherName'] as String,
      title: json['title'] as String,
      targetGroupIds: List<String>.from(json['targetGroupIds'] as List),
      targetGroupNames: List<String>.from(json['targetGroupNames'] as List),
      hasSchedule: json['hasSchedule'] as bool,
      startTime: json['startTime'] != null
          ? (json['startTime'] as Timestamp).toDate()
          : null,
      endTime: json['endTime'] != null
          ? (json['endTime'] as Timestamp).toDate()
          : null,
      examDate: json['examDate'] != null
          ? (json['examDate'] as Timestamp).toDate()
          : null,
      questions: (json['questions'] as List?)
              ?.map((q) => ExamQuestionModel.fromJson(q as Map<String, dynamic>))
              .toList() ??
          [],
      status: ExamStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ExamStatus.draft,
      ),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
      totalQuestions: json['totalQuestions'] as int,
      totalSubmissions: json['totalSubmissions'] as int? ?? 0,
      averageScore: (json['averageScore'] as num?)?.toDouble() ?? 0.0,
    );
  }

  factory ExamModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExamModel.fromJson({...data, 'id': doc.id});
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'targetGroupIds': targetGroupIds,
      'targetGroupNames': targetGroupNames,
      'hasSchedule': hasSchedule,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'examDate': examDate != null ? Timestamp.fromDate(examDate!) : null,
      'questions': questions.map((q) => q.toJson()).toList(),
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'totalQuestions': totalQuestions,
      'totalSubmissions': totalSubmissions,
      'averageScore': averageScore,
    };
  }

  Map<String, dynamic> toFirestore() => toJson();

  ExamModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    String? title,
    List<String>? targetGroupIds,
    List<String>? targetGroupNames,
    bool? hasSchedule,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? examDate,
    List<ExamQuestionModel>? questions,
    ExamStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalQuestions,
    int? totalSubmissions,
    double? averageScore,
  }) {
    return ExamModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      title: title ?? this.title,
      targetGroupIds: targetGroupIds ?? this.targetGroupIds,
      targetGroupNames: targetGroupNames ?? this.targetGroupNames,
      hasSchedule: hasSchedule ?? this.hasSchedule,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      examDate: examDate ?? this.examDate,
      questions: questions ?? this.questions,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      totalSubmissions: totalSubmissions ?? this.totalSubmissions,
      averageScore: averageScore ?? this.averageScore,
    );
  }

  // Helper: Check if exam is available now
  bool get isAvailableNow {
    if (!hasSchedule) return status == ExamStatus.published;
    
    final now = DateTime.now();
    
    // Check date
    if (examDate != null) {
      final examDay = DateTime(examDate!.year, examDate!.month, examDate!.day);
      final today = DateTime(now.year, now.month, now.day);
      if (!examDay.isAtSameMomentAs(today)) return false;
    }
    
    // Check time range (inclusive of start and end times)
    if (startTime != null && endTime != null) {
      final currentTime = DateTime(now.year, now.month, now.day, now.hour, now.minute);
      final start = DateTime(now.year, now.month, now.day, startTime!.hour, startTime!.minute);
      final end = DateTime(now.year, now.month, now.day, endTime!.hour, endTime!.minute);
      
      // ✅ Allow exam at exact start time (>=) and exact end time (<=)
      return (currentTime.isAtSameMomentAs(start) || currentTime.isAfter(start)) && 
             (currentTime.isAtSameMomentAs(end) || currentTime.isBefore(end));
    }
    
    return status == ExamStatus.published;
  }

  // Helper: Get exam status message
  String get statusMessage {
    if (status == ExamStatus.draft) return 'مسودة';
    if (status == ExamStatus.archived) return 'مؤرشف';
    
    if (!hasSchedule) return 'متاح الآن';
    
    final now = DateTime.now();
    
    if (examDate != null) {
      final examDay = DateTime(examDate!.year, examDate!.month, examDate!.day);
      final today = DateTime(now.year, now.month, now.day);
      
      if (examDay.isBefore(today)) return 'انتهى';
      if (examDay.isAfter(today)) return 'قادم';
    }
    
    if (startTime != null && endTime != null) {
      final currentTime = DateTime(now.year, now.month, now.day, now.hour, now.minute);
      final start = DateTime(now.year, now.month, now.day, startTime!.hour, startTime!.minute);
      final end = DateTime(now.year, now.month, now.day, endTime!.hour, endTime!.minute);
      
      if (currentTime.isBefore(start)) return 'لم يبدأ';
      // ✅ Allow status message to show "متاح الآن" at exact end time
      if (currentTime.isAfter(end)) return 'انتهى';
      return 'متاح الآن';
    }
    
    return 'متاح';
  }

  // ✅ Override == and hashCode to fix duplicate exams issue
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExamModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
