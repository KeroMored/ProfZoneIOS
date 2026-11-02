import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/students_remote_datasource.dart';
import '../models/student_model.dart';

abstract class StudentsRepository {
  Future<({PaginatedStudents? data, Failure? failure})> getStudents({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? startAfter,
    String? searchQuery,
    StudentStatus? statusFilter,
    String? gradeFilter,
  });

  Future<({StudentModel? student, Failure? failure})> getStudentByCode(
    String studentCode,
  );

  Future<({StudentModel? student, Failure? failure})> getStudentByPhone(
    String phone,
  );

  Future<({StudentModel? student, Failure? failure})> createStudent(
    StudentModel student,
  );

  Future<({Failure? failure})> updateStudent(StudentModel student);

  Future<({Failure? failure})> archiveStudent(String studentId);

  Future<({Failure? failure})> deleteStudent(String studentId);

  Future<({Failure? failure})> linkStudentToTeacher({
    required String teacherId,
    required String studentId,
    required String groupId,
  });

  Future<({Failure? failure})> unlinkStudentFromTeacher({
    required String teacherId,
    required String studentId,
  });

  Future<({bool isLinked, Failure? failure})> isStudentLinkedToTeacher({
    required String teacherId,
    required String studentId,
  });

  Future<({String? code, Failure? failure})> generateStudentCode();
}

class StudentsRepositoryImpl implements StudentsRepository {
  final StudentsRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  StudentsRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  @override
  Future<({PaginatedStudents? data, Failure? failure})> getStudents({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? startAfter,
    String? searchQuery,
    StudentStatus? statusFilter,
    String? gradeFilter,
  }) async {
    if (!await networkInfo.isConnected) {
      return (
        data: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final data = await remoteDataSource.getStudents(
        teacherId: teacherId,
        limit: limit,
        startAfter: startAfter,
        searchQuery: searchQuery,
        statusFilter: statusFilter,
        gradeFilter: gradeFilter,
      );
      return (data: data, failure: null);
    } on ServerException catch (e) {
      return (data: null, failure: ServerFailure(e.message));
    } catch (e) {
      return (
        data: null,
        failure: const ServerFailure('Failed to load students')
      );
    }
  }

  @override
  Future<({StudentModel? student, Failure? failure})> getStudentByCode(
    String studentCode,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        student: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final student = await remoteDataSource.getStudentByCode(studentCode);
      return (student: student, failure: null);
    } catch (e) {
      return (
        student: null,
        failure: const ServerFailure('Failed to find student')
      );
    }
  }

  @override
  Future<({StudentModel? student, Failure? failure})> getStudentByPhone(
    String phone,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        student: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final student = await remoteDataSource.getStudentByPhone(phone);
      return (student: student, failure: null);
    } catch (e) {
      return (
        student: null,
        failure: const ServerFailure('Failed to find student')
      );
    }
  }

  @override
  Future<({StudentModel? student, Failure? failure})> createStudent(
    StudentModel student,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        student: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final created = await remoteDataSource.createStudent(student);
      return (student: created, failure: null);
    } on ServerException catch (e) {
      return (student: null, failure: ServerFailure(e.message));
    } catch (e) {
      return (
        student: null,
        failure: const ServerFailure('Failed to create student')
      );
    }
  }

  @override
  Future<({Failure? failure})> updateStudent(StudentModel student) async {
    if (!await networkInfo.isConnected) {
      return (failure: const NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updateStudent(student);
      return (failure: null);
    } on ServerException catch (e) {
      return (failure: ServerFailure(e.message));
    } catch (e) {
      return (failure: const ServerFailure('Failed to update student'));
    }
  }

  @override
  Future<({Failure? failure})> archiveStudent(String studentId) async {
    if (!await networkInfo.isConnected) {
      return (failure: const NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.archiveStudent(studentId);
      return (failure: null);
    } catch (e) {
      return (failure: const ServerFailure('Failed to archive student'));
    }
  }

  @override
  Future<({Failure? failure})> deleteStudent(String studentId) async {
    if (!await networkInfo.isConnected) {
      return (failure: const NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deleteStudent(studentId);
      return (failure: null);
    } catch (e) {
      return (failure: const ServerFailure('Failed to delete student'));
    }
  }

  @override
  Future<({Failure? failure})> linkStudentToTeacher({
    required String teacherId,
    required String studentId,
    required String groupId,
  }) async {
    if (!await networkInfo.isConnected) {
      return (failure: const NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.linkStudentToTeacher(
        teacherId: teacherId,
        studentId: studentId,
        groupId: groupId,
      );
      return (failure: null);
    } catch (e) {
      return (failure: const ServerFailure('Failed to link student'));
    }
  }

  @override
  Future<({Failure? failure})> unlinkStudentFromTeacher({
    required String teacherId,
    required String studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return (failure: const NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.unlinkStudentFromTeacher(
        teacherId: teacherId,
        studentId: studentId,
      );
      return (failure: null);
    } catch (e) {
      return (failure: const ServerFailure('Failed to unlink student'));
    }
  }

  @override
  Future<({bool isLinked, Failure? failure})> isStudentLinkedToTeacher({
    required String teacherId,
    required String studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return (
        isLinked: false,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final isLinked = await remoteDataSource.isStudentLinkedToTeacher(
        teacherId: teacherId,
        studentId: studentId,
      );
      return (isLinked: isLinked, failure: null);
    } catch (e) {
      return (
        isLinked: false,
        failure: const ServerFailure('Failed to check link')
      );
    }
  }

  @override
  Future<({String? code, Failure? failure})> generateStudentCode() async {
    if (!await networkInfo.isConnected) {
      return (
        code: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final code = await remoteDataSource.generateStudentCode();
      return (code: code, failure: null);
    } catch (e) {
      return (
        code: null,
        failure: const ServerFailure('Failed to generate code')
      );
    }
  }
}
