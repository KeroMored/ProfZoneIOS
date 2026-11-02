import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/exams_local_datasource.dart';
import '../datasources/exams_remote_datasource.dart';
import '../models/exam_model.dart';
import '../models/exam_submission_model.dart';

abstract class ExamsRepository {
  Future<Either<Failure, String>> createExam(ExamModel exam, {bool publishImmediately = false});
  Future<Either<Failure, void>> updateExam(ExamModel exam);
  Future<Either<Failure, void>> deleteExam(String examId);
  Future<Either<Failure, ExamModel>> getExam(String examId);
  Future<Either<Failure, List<ExamModel>>> getTeacherExams(String teacherId, {ExamStatus? status});
  Future<Either<Failure, List<ExamModel>>> getStudentExams(List<String> groupIds);
  Future<Either<Failure, void>> saveDraft(ExamModel exam);
  Future<Either<Failure, ExamModel?>> getDraft(String examId);
  Future<Either<Failure, List<ExamModel>>> getAllDrafts(String teacherId);
  Future<Either<Failure, void>> deleteDraft(String examId);
  Future<Either<Failure, String>> publishDraft(ExamModel exam);
  Future<Either<Failure, void>> submitExam(ExamSubmissionModel submission);
  Future<Either<Failure, List<ExamSubmissionModel>>> getStudentSubmissions(String studentId);
}

class ExamsRepositoryImpl implements ExamsRepository {
  final ExamsRemoteDataSource remoteDataSource;
  final ExamsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  ExamsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, String>> createExam(
    ExamModel exam, {
    bool publishImmediately = false,
  }) async {
    try {
      if (!await networkInfo.isConnected) {
        // Save as draft offline
        await localDataSource.cacheDraftExam(exam);
        return Right(exam.id);
      }

      // Create exam online
      final examId = await remoteDataSource.createExam(exam);

      // Delete draft if exists
      await localDataSource.deleteDraftExam(exam.id);

      return Right(examId);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateExam(ExamModel exam) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      await remoteDataSource.updateExam(exam);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteExam(String examId) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      await remoteDataSource.deleteExam(examId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ExamModel>> getExam(String examId) async {
    try {
      if (!await networkInfo.isConnected) {
        // Try to get from local cache
        final draft = await localDataSource.getDraftExam(examId);
        if (draft != null) {
          return Right(draft);
        }
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      final exam = await remoteDataSource.getExam(examId);
      return Right(exam);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ExamModel>>> getTeacherExams(
    String teacherId, {
    ExamStatus? status,
  }) async {
    try {
      if (!await networkInfo.isConnected) {
        // Return drafts only when offline
        final drafts = await localDataSource.getAllDraftExams(teacherId);
        return Right(drafts);
      }

      final exams = await remoteDataSource.getTeacherExams(teacherId, status: status);
      return Right(exams);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveDraft(ExamModel exam) async {
    try {
      await localDataSource.cacheDraftExam(exam);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ExamModel?>> getDraft(String examId) async {
    try {
      final draft = await localDataSource.getDraftExam(examId);
      return Right(draft);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ExamModel>>> getAllDrafts(String teacherId) async {
    try {
      final drafts = await localDataSource.getAllDraftExams(teacherId);
      return Right(drafts);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDraft(String examId) async {
    try {
      await localDataSource.deleteDraftExam(examId);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> publishDraft(ExamModel exam) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت للنشر'));
      }

      // Publish to Firestore
      final updatedExam = exam.copyWith(
        status: ExamStatus.published,
        updatedAt: DateTime.now(),
      );

      final examId = await remoteDataSource.createExam(updatedExam);

      // Delete local draft
      await localDataSource.deleteDraftExam(exam.id);

      return Right(examId);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ExamModel>>> getStudentExams(
    List<String> groupIds,
  ) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      final exams = await remoteDataSource.getExamsForGroups(groupIds);
      return Right(exams);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> submitExam(ExamSubmissionModel submission) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      await remoteDataSource.submitExam(submission);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ExamSubmissionModel>>> getStudentSubmissions(
    String studentId,
  ) async {
    try {
      if (!await networkInfo.isConnected) {
        return const Left(NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }

      final submissions = await remoteDataSource.getStudentSubmissions(studentId);
      return Right(submissions);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
