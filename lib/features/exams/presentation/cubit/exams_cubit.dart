// ignore_for_file: avoid_print

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/exam_model.dart';
import '../../data/models/exam_submission_model.dart';
import '../../data/repositories/exams_repository_impl.dart';
import 'exams_state.dart';

class ExamsCubit extends Cubit<ExamsState> {
  final ExamsRepository repository;

  ExamsCubit({required this.repository}) : super(ExamsInitial());

  Future<void> loadTeacherExams(String teacherId) async {
    emit(ExamsLoading());

    // Load both published/archived exams and drafts
    final examsResult = await repository.getTeacherExams(teacherId);
    final draftsResult = await repository.getAllDrafts(teacherId);

    examsResult.fold(
      (failure) => emit(ExamsError(failure.message)),
      (exams) {
        draftsResult.fold(
          (failure) => emit(ExamsError(failure.message)),
          (drafts) => emit(ExamsLoaded(exams: exams, drafts: drafts)),
        );
      },
    );
  }

  Future<void> loadExamDetail(String examId) async {
    emit(ExamsLoading());

    final result = await repository.getExam(examId);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (exam) => emit(ExamDetailLoaded(exam)),
    );
  }

  Future<void> saveDraft(ExamModel exam) async {
    emit(DraftSaving());

    final result = await repository.saveDraft(exam);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (_) => emit(DraftSaved()),
    );
  }

  Future<void> loadDraft(String examId) async {
    emit(DraftLoading());

    final result = await repository.getDraft(examId);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (exam) {
        if (exam != null) {
          emit(DraftLoaded(exam));
        } else {
          emit(const ExamsError('المسودة غير موجودة'));
        }
      },
    );
  }

  Future<void> createExam(
    ExamModel exam, {
    bool saveAsDraft = false,
  }) async {
    emit(ExamCreating());

    if (saveAsDraft) {
      // Save as draft locally
      final result = await repository.saveDraft(exam);
      result.fold(
        (failure) => emit(ExamsError(failure.message)),
        (_) => emit(ExamCreated(examId: exam.id, isDraft: true)),
      );
    } else {
      // Publish immediately
      final publishedExam = exam.copyWith(
        status: ExamStatus.published,
        updatedAt: DateTime.now(),
      );

      final result = await repository.createExam(publishedExam);
      result.fold(
        (failure) => emit(ExamsError(failure.message)),
        (examId) => emit(ExamCreated(examId: examId, isDraft: false)),
      );
    }
  }

  Future<void> publishDraft(ExamModel exam) async {
    emit(ExamPublishing());

    final result = await repository.publishDraft(exam);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (examId) => emit(ExamPublished(examId)),
    );
  }

  Future<void> updateExam(ExamModel exam) async {
    emit(ExamUpdating());

    final updatedExam = exam.copyWith(updatedAt: DateTime.now());
    final result = await repository.updateExam(updatedExam);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (_) => emit(ExamUpdated()),
    );
  }

  Future<void> deleteExam(String examId, {bool isDraft = false}) async {
    emit(ExamDeleting());

    if (isDraft) {
      final result = await repository.deleteDraft(examId);
      result.fold(
        (failure) => emit(ExamsError(failure.message)),
        (_) => emit(ExamDeleted()),
      );
    } else {
      final result = await repository.deleteExam(examId);
      result.fold(
        (failure) => emit(ExamsError(failure.message)),
        (_) => emit(ExamDeleted()),
      );
    }
  }

  Future<void> archiveExam(ExamModel exam) async {
    emit(ExamUpdating());

    final archivedExam = exam.copyWith(
      status: ExamStatus.archived,
      updatedAt: DateTime.now(),
    );

    final result = await repository.updateExam(archivedExam);

    result.fold(
      (failure) => emit(ExamsError(failure.message)),
      (_) => emit(ExamUpdated()),
    );
  }

  // Load exams for student
  Future<void> loadStudentExams({
    required String studentId,
    required List<String> groupIds,
  }) async {
    // Debug logging with stack trace to identify caller
    print('📝 ========== loadStudentExams CALLED ==========');
    print('📝 Loading exams for student: $studentId');
    print('📝 Student is in ${groupIds.length} groups: $groupIds');
    print('📝 Called from: ${StackTrace.current.toString().split('\n').take(5).join('\n')}');
    print('📝 ============================================');
    
    emit(ExamsLoading());

    try {
      final result = await repository.getStudentExams(groupIds);

      result.fold(
        (failure) {
          print('❌ Failed to load exams: ${failure.message}');
          emit(ExamsError(failure.message));
        },
        (exams) async {
          print('✅ Found ${exams.length} exams from repository');
          for (var exam in exams) {
            print('  - "${exam.title}" (Groups: ${exam.targetGroupIds})');
          }
          
          final now = DateTime.now();

          // Get student's submissions
          final submissionsResult = await repository.getStudentSubmissions(studentId);
          final submittedExamIds = <String>{};
          
          submissionsResult.fold(
            (_) {}, // Ignore error, continue with empty set
            (submissions) {
              submittedExamIds.addAll(submissions.map((s) => s.examId));
            },
          );

          // Filter available exams (متاحة الآن)
          final availableExams = exams.where((exam) {
            // Published exams only
            if (exam.status != ExamStatus.published) return false;

            // Check if student already completed this exam
            if (submittedExamIds.contains(exam.id)) return false;
            
            // If no schedule, it's always available
            if (!exam.hasSchedule) return true;

            // If has schedule, check if it's in the time window
            if (exam.examDate != null) {
              final examDateTime = exam.examDate!;
              final today = DateTime(now.year, now.month, now.day);
              final examDay = DateTime(
                examDateTime.year,
                examDateTime.month,
                examDateTime.day,
              );

              // Must be on the same day
              if (today != examDay) return false;

              // Check time window
              if (exam.startTime != null) {
                final startDateTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  exam.startTime!.hour,
                  exam.startTime!.minute,
                );

                // Not yet started
                if (now.isBefore(startDateTime)) return false;
              }

              if (exam.endTime != null) {
                final endDateTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  exam.endTime!.hour,
                  exam.endTime!.minute,
                );

                // Already ended
                if (now.isAfter(endDateTime)) return false;
              }

              return true;
            }

            return true;
          }).toList();

          // Filter upcoming exams (قادمة)
          final upcomingExams = exams.where((exam) {
            if (exam.status != ExamStatus.published) return false;
            if (submittedExamIds.contains(exam.id)) return false;
            if (!exam.hasSchedule) return false;

            if (exam.examDate != null) {
              final examDateTime = exam.examDate!;
              final today = DateTime(now.year, now.month, now.day);
              final examDay = DateTime(
                examDateTime.year,
                examDateTime.month,
                examDateTime.day,
              );

              // Exam is in the future
              if (examDay.isAfter(today)) return true;

              // Exam is today but hasn't started yet
              if (examDay == today && exam.startTime != null) {
                final startDateTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  exam.startTime!.hour,
                  exam.startTime!.minute,
                );

                return now.isBefore(startDateTime);
              }
            }

            return false;
          }).toList();

          // Filter completed exams (مكتملة)
          final completedExams = exams.where((exam) {
            return submittedExamIds.contains(exam.id);
          }).toList();

          emit(StudentExamsLoaded(
            availableExams: availableExams,
            upcomingExams: upcomingExams,
            completedExams: completedExams,
          ));
          
          // Debug: Print filtered results
          print('📊 Filtered exams results:');
          print('  - Available: ${availableExams.length}');
          print('  - Upcoming: ${upcomingExams.length}');
          print('  - Completed: ${completedExams.length}');
        },
      );
    } catch (e) {
      emit(ExamsError('فشل تحميل الامتحانات: $e'));
    }
  }

  // Submit exam
  Future<void> submitExam(ExamSubmissionModel submission) async {
    emit(ExamSubmitting());

    try {
      final result = await repository.submitExam(submission);

      result.fold(
        (failure) => emit(ExamsError(failure.message)),
        (_) => emit(ExamSubmitted(submission)),
      );
    } catch (e) {
      emit(ExamsError('فشل إرسال الامتحان: $e'));
    }
  }
}
