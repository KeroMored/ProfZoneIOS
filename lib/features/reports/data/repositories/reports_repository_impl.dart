import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/reports_remote_datasource.dart';
import '../models/report_model.dart';

abstract class ReportsRepository {
  Future<Either<Failure, AttendanceReportData>> generateAttendanceReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<Either<Failure, PaymentReportData>> generatePaymentReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<Either<Failure, HomeworkReportData>> generateHomeworkReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<Either<Failure, ReportModel>> saveReport(ReportModel report);
  Future<Either<Failure, List<ReportModel>>> getReports(String teacherId);
  Future<Either<Failure, void>> deleteReport(String id);
}

class ReportsRepositoryImpl implements ReportsRepository {
  final ReportsRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  ReportsRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, AttendanceReportData>> generateAttendanceReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.generateAttendanceReport(
        teacherId: teacherId,
        startDate: startDate,
        endDate: endDate,
        groupId: groupId,
        studentId: studentId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PaymentReportData>> generatePaymentReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.generatePaymentReport(
        teacherId: teacherId,
        startDate: startDate,
        endDate: endDate,
        groupId: groupId,
        studentId: studentId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, HomeworkReportData>> generateHomeworkReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.generateHomeworkReport(
        teacherId: teacherId,
        startDate: startDate,
        endDate: endDate,
        groupId: groupId,
        studentId: studentId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ReportModel>> saveReport(ReportModel report) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.saveReport(report);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ReportModel>>> getReports(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getReports(teacherId);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteReport(String id) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deleteReport(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
