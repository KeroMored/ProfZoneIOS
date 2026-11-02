import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/homework_remote_datasource.dart';
import '../models/homework_model.dart';
import '../models/homework_submission_model.dart';

abstract class HomeworkRepository {
  // CRUD Operations
  Future<Either<Failure, HomeworkModel>> createHomework(HomeworkModel homework);
  Future<Either<Failure, List<HomeworkModel>>> getHomework(
    String teacherId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  });
  Future<Either<Failure, HomeworkModel>> getHomeworkById(String id);
  Future<Either<Failure, void>> updateHomework(HomeworkModel homework);
  Future<Either<Failure, void>> deleteHomework(String id);
  Future<Either<Failure, void>> archiveHomework(String id);

  // Submissions
  Future<Either<Failure, void>> createSubmissions(
    String homeworkId,
    List<String> studentIds,
  );
  Future<Either<Failure, List<HomeworkSubmissionModel>>> getSubmissions(
    String homeworkId,
  );
  Future<Either<Failure, HomeworkSubmissionModel>> getSubmissionById(String id);
  Future<Either<Failure, void>> updateSubmission(
    HomeworkSubmissionModel submission,
  );
  Future<Either<Failure, void>> markAsCompleted(String submissionId);
  Future<Either<Failure, void>> reviewSubmission(
    String submissionId,
    String notes,
    int score,
  );

  // Queries
  Future<Either<Failure, List<HomeworkModel>>> getStudentHomework(
    String teacherId,
    String studentId,
  );
  Future<Either<Failure, List<HomeworkModel>>> getHomeworkByGroup(
    String teacherId,
    String groupId,
  );
  Future<Either<Failure, List<HomeworkModel>>> getHomeworkByGrade(
    String teacherId,
    int grade,
  );

  // File Upload
  Future<Either<Failure, String>> uploadImage(File file);
  Future<Either<Failure, String>> uploadPDF(File file);
}

class HomeworkRepositoryImpl implements HomeworkRepository {
  final HomeworkRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  HomeworkRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  // ============ CRUD OPERATIONS ============

  @override
  Future<Either<Failure, HomeworkModel>> createHomework(
    HomeworkModel homework,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.createHomework(homework);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<HomeworkModel>>> getHomework(
    String teacherId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getHomework(
        teacherId,
        limit: limit,
        startAfter: startAfter,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, HomeworkModel>> getHomeworkById(String id) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getHomeworkById(id);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateHomework(HomeworkModel homework) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updateHomework(homework);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteHomework(String id) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deleteHomework(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> archiveHomework(String id) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.archiveHomework(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ SUBMISSIONS ============

  @override
  Future<Either<Failure, void>> createSubmissions(
    String homeworkId,
    List<String> studentIds,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.createSubmissions(homeworkId, studentIds);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<HomeworkSubmissionModel>>> getSubmissions(
    String homeworkId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getSubmissions(homeworkId);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, HomeworkSubmissionModel>> getSubmissionById(
    String id,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getSubmissionById(id);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSubmission(
    HomeworkSubmissionModel submission,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updateSubmission(submission);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsCompleted(String submissionId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.markAsCompleted(submissionId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> reviewSubmission(
    String submissionId,
    String notes,
    int score,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.reviewSubmission(submissionId, notes, score);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ QUERIES ============

  @override
  Future<Either<Failure, List<HomeworkModel>>> getStudentHomework(
    String teacherId,
    String studentId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getStudentHomework(
        teacherId,
        studentId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<HomeworkModel>>> getHomeworkByGroup(
    String teacherId,
    String groupId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getHomeworkByGroup(
        teacherId,
        groupId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<HomeworkModel>>> getHomeworkByGrade(
    String teacherId,
    int grade,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getHomeworkByGrade(
        teacherId,
        grade,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ FILE UPLOAD ============

  @override
  Future<Either<Failure, String>> uploadImage(File file) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.uploadImage(file);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> uploadPDF(File file) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.uploadPDF(file);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
