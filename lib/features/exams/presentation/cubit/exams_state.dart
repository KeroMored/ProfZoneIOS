import 'package:equatable/equatable.dart';

import '../../data/models/exam_model.dart';
import '../../data/models/exam_submission_model.dart';

abstract class ExamsState extends Equatable {
  const ExamsState();

  @override
  List<Object?> get props => [];
}

class ExamsInitial extends ExamsState {}

class ExamsLoading extends ExamsState {}

class ExamsLoaded extends ExamsState {
  final List<ExamModel> exams;
  final List<ExamModel> drafts;

  const ExamsLoaded({
    required this.exams,
    required this.drafts,
  });

  @override
  List<Object?> get props => [exams, drafts];
  
  @override
  String toString() => 'ExamsLoaded(exams: ${exams.length}, drafts: ${drafts.length})';
}

class ExamDetailLoaded extends ExamsState {
  final ExamModel exam;

  const ExamDetailLoaded(this.exam);

  @override
  List<Object?> get props => [exam];
  
  @override
  String toString() => 'ExamDetailLoaded(examId: ${exam.id})';
}

class ExamCreating extends ExamsState {}

class ExamCreated extends ExamsState {
  final String examId;
  final bool isDraft;

  const ExamCreated({
    required this.examId,
    required this.isDraft,
  });

  @override
  List<Object?> get props => [examId, isDraft];
}

class ExamUpdating extends ExamsState {}

class ExamUpdated extends ExamsState {}

class ExamDeleting extends ExamsState {}

class ExamDeleted extends ExamsState {}

class ExamPublishing extends ExamsState {}

class ExamPublished extends ExamsState {
  final String examId;

  const ExamPublished(this.examId);

  @override
  List<Object?> get props => [examId];
}

class ExamsError extends ExamsState {
  final String message;

  const ExamsError(this.message);

  @override
  List<Object?> get props => [message];
}

// Draft-specific states
class DraftSaving extends ExamsState {}

class DraftSaved extends ExamsState {}

class DraftLoading extends ExamsState {}

class DraftLoaded extends ExamsState {
  final ExamModel exam;

  const DraftLoaded(this.exam);

  @override
  List<Object?> get props => [exam];
  
  @override
  String toString() => 'DraftLoaded(examId: ${exam.id})';
}

// Student exams states
class StudentExamsLoaded extends ExamsState {
  final List<ExamModel> availableExams; // متاحة الآن
  final List<ExamModel> upcomingExams;  // قادمة
  final List<ExamModel> completedExams; // مكتملة

  const StudentExamsLoaded({
    required this.availableExams,
    required this.upcomingExams,
    required this.completedExams,
  });

  @override
  List<Object?> get props => [availableExams, upcomingExams, completedExams];
  
  @override
  String toString() => 'StudentExamsLoaded(available: ${availableExams.length}, upcoming: ${upcomingExams.length}, completed: ${completedExams.length})';
}

// Exam submission states
class ExamSubmitting extends ExamsState {}

class ExamSubmitted extends ExamsState {
  final ExamSubmissionModel submission;

  const ExamSubmitted(this.submission);

  @override
  List<Object?> get props => [submission];
  
  @override
  String toString() => 'ExamSubmitted(submissionId: ${submission.id})';
}
