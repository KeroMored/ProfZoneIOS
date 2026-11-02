import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/homework_model.dart';
import '../../data/models/homework_submission_model.dart';
import '../../data/repositories/homework_repository_impl.dart';
import 'homework_state.dart';

class HomeworkCubit extends Cubit<HomeworkState> {
  final HomeworkRepository repository;
  final Uuid uuid;

  String? _currentTeacherId;
  DocumentSnapshot? _lastDocument;

  HomeworkCubit({
    required this.repository,
    required this.uuid,
  }) : super(HomeworkInitial());

  // ============ CRUD OPERATIONS ============

  Future<void> loadHomework(
    String teacherId, {
    bool refresh = false,
  }) async {
    if (refresh) {
      _lastDocument = null;
    }

    emit(HomeworkLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getHomework(
      teacherId,
      limit: 20,
      startAfter: _lastDocument,
    );

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homeworkList) {
        emit(HomeworkListLoaded(
          homeworkList: homeworkList,
          hasMore: homeworkList.length == 20,
        ));
      },
    );
  }

  Future<void> loadHomeworkById(String id) async {
    emit(HomeworkLoading());

    final result = await repository.getHomeworkById(id);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homework) => emit(HomeworkDetailLoaded(homework)),
    );
  }

  Future<void> createHomework({
    required String teacherId,
    required String teacherName,
    required String title,
    required String description,
    required DateTime deadline,
    required HomeworkAssignmentType assignmentType,
    List<String> studentIds = const [],
    List<String> groupIds = const [],
    int? grade,
    List<AttachmentModel> attachments = const [],
  }) async {
    emit(HomeworkLoading());

    final homework = HomeworkModel(
      id: uuid.v4(),
      teacherId: teacherId,
      teacherName: teacherName,
      title: title,
      description: description,
      deadline: deadline,
      assignmentType: assignmentType,
      studentIds: studentIds,
      groupIds: groupIds,
      grade: grade,
      attachments: attachments,
      imageUrls: attachments.where((a) => a.type == 'image').map((a) => a.url).toList(),
      pdfUrls: attachments.where((a) => a.type == 'pdf').map((a) => a.url).toList(),
      totalAssigned: studentIds.length,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final result = await repository.createHomework(homework);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (created) {
        emit(HomeworkCreated(created));
        if (_currentTeacherId != null) {
          loadHomework(_currentTeacherId!, refresh: true);
        }
      },
    );
  }

  Future<void> updateHomework(HomeworkModel homework) async {
    emit(HomeworkLoading());

    final updatedHomework = homework.copyWith(
      updatedAt: DateTime.now(),
    );

    final result = await repository.updateHomework(updatedHomework);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) {
        emit(HomeworkUpdated());
        if (_currentTeacherId != null) {
          loadHomework(_currentTeacherId!, refresh: true);
        }
      },
    );
  }

  Future<void> deleteHomework(String id) async {
    emit(HomeworkLoading());

    final result = await repository.deleteHomework(id);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) {
        emit(HomeworkDeleted());
        if (_currentTeacherId != null) {
          loadHomework(_currentTeacherId!, refresh: true);
        }
      },
    );
  }

  Future<void> archiveHomework(String id) async {
    emit(HomeworkLoading());

    final result = await repository.archiveHomework(id);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) {
        emit(HomeworkArchived());
        if (_currentTeacherId != null) {
          loadHomework(_currentTeacherId!, refresh: true);
        }
      },
    );
  }

  // ============ SUBMISSIONS ============

  Future<void> createSubmissions(
    String homeworkId,
    List<String> studentIds,
  ) async {
    final result = await repository.createSubmissions(homeworkId, studentIds);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) {},
    );
  }

  Future<void> loadSubmissions(String homeworkId) async {
    emit(HomeworkLoading());

    final result = await repository.getSubmissions(homeworkId);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (submissions) {
        final totalCount = submissions.length;
        final completedCount = submissions
            .where((s) =>
                s.status == SubmissionStatus.completed ||
                s.status == SubmissionStatus.reviewed)
            .length;
        final pendingCount = totalCount - completedCount;

        emit(SubmissionsLoaded(
          submissions: submissions,
          totalCount: totalCount,
          completedCount: completedCount,
          pendingCount: pendingCount,
        ));
      },
    );
  }

  Future<void> markAsCompleted(String submissionId) async {
    final result = await repository.markAsCompleted(submissionId);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) => emit(SubmissionMarkedAsCompleted()),
    );
  }

  Future<void> reviewSubmission(
    String submissionId,
    String notes,
    int score,
  ) async {
    final result = await repository.reviewSubmission(
      submissionId,
      notes,
      score,
    );

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (_) => emit(SubmissionReviewed()),
    );
  }

  // ============ QUERIES ============

  Future<void> loadStudentHomework(
    String teacherId,
    String studentId,
  ) async {
    emit(HomeworkLoading());

    final homeworkResult = await repository.getStudentHomework(
      teacherId,
      studentId,
    );

    homeworkResult.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homework) async {
        final submissions = <HomeworkSubmissionModel>[];
        int pendingCount = 0;
        int completedCount = 0;

        for (final hw in homework) {
          final subResult = await repository.getSubmissions(hw.id);
          subResult.fold(
            (failure) {},
            (subs) {
              final studentSub = subs.firstWhere(
                (s) => s.studentId == studentId,
                orElse: () => HomeworkSubmissionModel(
                  id: '',
                  homeworkId: hw.id,
                  studentId: studentId,
                  studentName: '',
                  studentCode: '',
                  teacherId: teacherId,
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ),
              );

              if (studentSub.id.isNotEmpty) {
                submissions.add(studentSub);
                if (studentSub.status == SubmissionStatus.pending) {
                  pendingCount++;
                } else {
                  completedCount++;
                }
              }
            },
          );
        }

        emit(StudentHomeworkLoaded(
          activeHomework: homework,
          submissions: submissions,
          pendingCount: pendingCount,
          completedCount: completedCount,
        ));
      },
    );
  }

  Future<void> loadHomeworkByGroup(
    String teacherId,
    String groupId,
  ) async {
    emit(HomeworkLoading());

    final result = await repository.getHomeworkByGroup(teacherId, groupId);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homework) => emit(HomeworkByGroupLoaded(
        homeworkList: homework,
        groupId: groupId,
      )),
    );
  }

  Future<void> loadHomeworkByGrade(
    String teacherId,
    int grade,
  ) async {
    emit(HomeworkLoading());

    final result = await repository.getHomeworkByGrade(teacherId, grade);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homework) => emit(HomeworkByGradeLoaded(
        homeworkList: homework,
        grade: grade,
      )),
    );
  }

  // ============ FILE UPLOAD ============

  Future<AttachmentModel?> uploadImage(File file) async {
    try {
      emit(FileUploadInProgress(
        progress: 0.5,
        fileName: file.path.split('/').last,
      ));

      final result = await repository.uploadImage(file);

      return result.fold(
        (failure) {
          emit(HomeworkError(failure.message));
          return null;
        },
        (url) {
          final attachment = AttachmentModel(
            id: uuid.v4(),
            name: file.path.split('/').last,
            url: url,
            type: 'image',
            size: file.lengthSync(),
          );

          emit(FileUploaded(fileUrl: url, fileType: 'image'));
          return attachment;
        },
      );
    } catch (e) {
      emit(HomeworkError(e.toString()));
      return null;
    }
  }

  Future<AttachmentModel?> uploadPDF(File file) async {
    try {
      emit(FileUploadInProgress(
        progress: 0.5,
        fileName: file.path.split('/').last,
      ));

      final result = await repository.uploadPDF(file);

      return result.fold(
        (failure) {
          emit(HomeworkError(failure.message));
          return null;
        },
        (url) {
          final attachment = AttachmentModel(
            id: uuid.v4(),
            name: file.path.split('/').last,
            url: url,
            type: 'pdf',
            size: file.lengthSync(),
          );

          emit(FileUploaded(fileUrl: url, fileType: 'pdf'));
          return attachment;
        },
      );
    } catch (e) {
      emit(HomeworkError(e.toString()));
      return null;
    }
  }

  // ============ FILTERS ============

  Future<void> filterByStatus(
    String teacherId,
    HomeworkStatus status,
  ) async {
    emit(HomeworkLoading());

    final result = await repository.getHomework(teacherId, limit: 100);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homeworkList) {
        final filtered = homeworkList.where((hw) => hw.status == status).toList();
        emit(HomeworkListLoaded(homeworkList: filtered, hasMore: false));
      },
    );
  }

  Future<void> searchHomework(
    String teacherId,
    String query,
  ) async {
    emit(HomeworkLoading());

    final result = await repository.getHomework(teacherId, limit: 100);

    result.fold(
      (failure) => emit(HomeworkError(failure.message)),
      (homeworkList) {
        final filtered = homeworkList
            .where((hw) =>
                hw.title.toLowerCase().contains(query.toLowerCase()) ||
                hw.description.toLowerCase().contains(query.toLowerCase()))
            .toList();
        emit(HomeworkListLoaded(homeworkList: filtered, hasMore: false));
      },
    );
  }
}
