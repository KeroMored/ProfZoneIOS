import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../data/models/dashboard_stats_model.dart';
import '../datasources/student_dashboard_remote_datasource.dart';
import '../models/student_dashboard_model.dart';

abstract class StudentDashboardRepository {
  Future<({List<TeacherCard>? teachers, Failure? failure})> getStudentTeachers(
    String studentId,
  );

  Future<({List<StudentUpcomingClass>? classes, Failure? failure})>
      getUpcomingClasses(String studentId);

  Future<({List<StudentAttendanceRecord>? records, Failure? failure})>
      getRecentAttendance(String studentId);

  Future<({List<StudentHomework>? homework, Failure? failure})>
      getRecentHomework(String studentId);

  Future<({PaymentSummary? summary, Failure? failure})> getPaymentSummary(
    String studentId,
  );

  Future<({List<Advertisement>? ads, Failure? failure})> getAdvertisements();
}

class StudentDashboardRepositoryImpl implements StudentDashboardRepository {
  final StudentDashboardRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  StudentDashboardRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  @override
  Future<({List<TeacherCard>? teachers, Failure? failure})> getStudentTeachers(
    String studentId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        teachers: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final teachers = await remoteDataSource.getStudentTeachers(studentId);
      return (teachers: teachers, failure: null);
    } on ServerException catch (e) {
      return (teachers: null, failure: ServerFailure(e.message));
    } catch (e) {
      return (
        teachers: <TeacherCard>[],
        failure: const ServerFailure('Failed to load teachers')
      );
    }
  }

  @override
  Future<({List<StudentUpcomingClass>? classes, Failure? failure})>
      getUpcomingClasses(String studentId) async {
    if (!await networkInfo.isConnected) {
      return (
        classes: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final classes = await remoteDataSource.getUpcomingClasses(studentId);
      return (classes: classes, failure: null);
    } catch (e) {
      return (
        classes: <StudentUpcomingClass>[],
        failure: const ServerFailure('Failed to load classes')
      );
    }
  }

  @override
  Future<({List<StudentAttendanceRecord>? records, Failure? failure})>
      getRecentAttendance(String studentId) async {
    if (!await networkInfo.isConnected) {
      return (
        records: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final records = await remoteDataSource.getRecentAttendance(studentId);
      return (records: records, failure: null);
    } catch (e) {
      return (
        records: <StudentAttendanceRecord>[],
        failure: const ServerFailure('Failed to load attendance')
      );
    }
  }

  @override
  Future<({List<StudentHomework>? homework, Failure? failure})>
      getRecentHomework(String studentId) async {
    if (!await networkInfo.isConnected) {
      return (
        homework: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final homework = await remoteDataSource.getRecentHomework(studentId);
      return (homework: homework, failure: null);
    } catch (e) {
      return (
        homework: <StudentHomework>[],
        failure: const ServerFailure('Failed to load homework')
      );
    }
  }

  @override
  Future<({PaymentSummary? summary, Failure? failure})> getPaymentSummary(
    String studentId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        summary: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final summary = await remoteDataSource.getPaymentSummary(studentId);
      return (summary: summary, failure: null);
    } catch (e) {
      return (
        summary: const PaymentSummary(),
        failure: const ServerFailure('Failed to load payment summary')
      );
    }
  }

  @override
  Future<({List<Advertisement>? ads, Failure? failure})>
      getAdvertisements() async {
    if (!await networkInfo.isConnected) {
      return (
        ads: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final ads = await remoteDataSource.getAdvertisements();
      return (ads: ads, failure: null);
    } catch (e) {
      return (
        ads: <Advertisement>[],
        failure: const ServerFailure('Failed to load ads')
      );
    }
  }
}
