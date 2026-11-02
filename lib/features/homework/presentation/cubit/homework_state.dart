import 'package:equatable/equatable.dart';

import '../../data/models/homework_model.dart';
import '../../data/models/homework_submission_model.dart';

abstract class HomeworkState extends Equatable {
  const HomeworkState();

  @override
  List<Object?> get props => [];
}

class HomeworkInitial extends HomeworkState {}

class HomeworkLoading extends HomeworkState {}

// Homework CRUD States
class HomeworkListLoaded extends HomeworkState {
  final List<HomeworkModel> homeworkList;
  final bool hasMore;

  const HomeworkListLoaded({
    required this.homeworkList,
    this.hasMore = true,
  });

  @override
  List<Object?> get props => [homeworkList, hasMore];
}

class HomeworkDetailLoaded extends HomeworkState {
  final HomeworkModel homework;

  const HomeworkDetailLoaded(this.homework);

  @override
  List<Object?> get props => [homework];
}

class HomeworkCreated extends HomeworkState {
  final HomeworkModel homework;

  const HomeworkCreated(this.homework);

  @override
  List<Object?> get props => [homework];
}

class HomeworkUpdated extends HomeworkState {}

class HomeworkDeleted extends HomeworkState {}

class HomeworkArchived extends HomeworkState {}

// Submission States
class SubmissionsLoaded extends HomeworkState {
  final List<HomeworkSubmissionModel> submissions;
  final int totalCount;
  final int completedCount;
  final int pendingCount;

  const SubmissionsLoaded({
    required this.submissions,
    required this.totalCount,
    required this.completedCount,
    required this.pendingCount,
  });

  @override
  List<Object?> get props => [
        submissions,
        totalCount,
        completedCount,
        pendingCount,
      ];
}

class SubmissionMarkedAsCompleted extends HomeworkState {}

class SubmissionReviewed extends HomeworkState {}

// Student View States
class StudentHomeworkLoaded extends HomeworkState {
  final List<HomeworkModel> activeHomework;
  final List<HomeworkSubmissionModel> submissions;
  final int pendingCount;
  final int completedCount;

  const StudentHomeworkLoaded({
    required this.activeHomework,
    required this.submissions,
    required this.pendingCount,
    required this.completedCount,
  });

  @override
  List<Object?> get props => [
        activeHomework,
        submissions,
        pendingCount,
        completedCount,
      ];
}

// File Upload States
class FileUploadInProgress extends HomeworkState {
  final double progress;
  final String fileName;

  const FileUploadInProgress({
    required this.progress,
    required this.fileName,
  });

  @override
  List<Object?> get props => [progress, fileName];
}

class FileUploaded extends HomeworkState {
  final String fileUrl;
  final String fileType;

  const FileUploaded({
    required this.fileUrl,
    required this.fileType,
  });

  @override
  List<Object?> get props => [fileUrl, fileType];
}

// Query States
class HomeworkByGroupLoaded extends HomeworkState {
  final List<HomeworkModel> homeworkList;
  final String groupId;

  const HomeworkByGroupLoaded({
    required this.homeworkList,
    required this.groupId,
  });

  @override
  List<Object?> get props => [homeworkList, groupId];
}

class HomeworkByGradeLoaded extends HomeworkState {
  final List<HomeworkModel> homeworkList;
  final int grade;

  const HomeworkByGradeLoaded({
    required this.homeworkList,
    required this.grade,
  });

  @override
  List<Object?> get props => [homeworkList, grade];
}

// Error State
class HomeworkError extends HomeworkState {
  final String message;

  const HomeworkError(this.message);

  @override
  List<Object?> get props => [message];
}
