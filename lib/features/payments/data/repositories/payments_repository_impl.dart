import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/payments_remote_datasource.dart';
import '../models/payment_ledger_model.dart';
import '../models/payment_model.dart';
import '../models/payment_type_model.dart';

abstract class PaymentsRepository {
  // Payment Types
  Future<Either<Failure, PaymentTypeModel>> createPaymentType(
    PaymentTypeModel paymentType,
  );
  Future<Either<Failure, void>> updatePaymentType(PaymentTypeModel paymentType);
  Future<Either<Failure, void>> deletePaymentType(String paymentTypeId);
  Future<Either<Failure, List<PaymentTypeModel>>> getPaymentTypes(
    String teacherId,
  );

  // Payments
  Future<Either<Failure, PaymentModel>> createPayment(PaymentModel payment);
  Future<Either<Failure, void>> updatePayment(PaymentModel payment);
  Future<Either<Failure, void>> deletePayment(String paymentId);
  Future<Either<Failure, List<PaymentModel>>> getPayments({
    required String teacherId,
    String? studentId,
    String? groupId,
    String? sessionId,
    PaymentStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  });

  // Payment Actions
  Future<Either<Failure, void>> markAsPaid(String paymentId, String paidBy);
  Future<Either<Failure, void>> markAsPending(String paymentId);
  Future<Either<Failure, void>> markAsCancelled(String paymentId);

  // Statistics
  Future<Either<Failure, Map<String, dynamic>>> getTeacherPaymentStats({
    required String teacherId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Either<Failure, Map<String, dynamic>>> getStudentPaymentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Either<Failure, PaymentLedgerModel>> getStudentLedger({
    required String teacherId,
    required String studentId,
  });

  Future<Either<Failure, List<PaymentModel>>> getOverduePayments(
    String teacherId,
  );

  Future<Either<Failure, List<PaymentModel>>> getTodayPayments(
    String teacherId,
  );
}

class PaymentsRepositoryImpl implements PaymentsRepository {
  final PaymentsRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  PaymentsRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  // ============ PAYMENT TYPES ============

  @override
  Future<Either<Failure, PaymentTypeModel>> createPaymentType(
    PaymentTypeModel paymentType,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.createPaymentType(paymentType);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updatePaymentType(
    PaymentTypeModel paymentType,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updatePaymentType(paymentType);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePaymentType(String paymentTypeId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deletePaymentType(paymentTypeId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentTypeModel>>> getPaymentTypes(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getPaymentTypes(teacherId);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ PAYMENTS ============

  @override
  Future<Either<Failure, PaymentModel>> createPayment(
    PaymentModel payment,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.createPayment(payment);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updatePayment(PaymentModel payment) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updatePayment(payment);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePayment(String paymentId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deletePayment(paymentId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentModel>>> getPayments({
    required String teacherId,
    String? studentId,
    String? groupId,
    String? sessionId,
    PaymentStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getPayments(
        teacherId: teacherId,
        studentId: studentId,
        groupId: groupId,
        sessionId: sessionId,
        status: status,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ PAYMENT ACTIONS ============

  @override
  Future<Either<Failure, void>> markAsPaid(
    String paymentId,
    String paidBy,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.markAsPaid(paymentId, paidBy);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsPending(String paymentId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.markAsPending(paymentId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsCancelled(String paymentId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.markAsCancelled(paymentId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ STATISTICS ============

  @override
  Future<Either<Failure, Map<String, dynamic>>> getTeacherPaymentStats({
    required String teacherId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getTeacherPaymentStats(
        teacherId: teacherId,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStudentPaymentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getStudentPaymentStats(
        teacherId: teacherId,
        studentId: studentId,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PaymentLedgerModel>> getStudentLedger({
    required String teacherId,
    required String studentId,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getStudentLedger(
        teacherId: teacherId,
        studentId: studentId,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentModel>>> getOverduePayments(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getOverduePayments(teacherId);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentModel>>> getTodayPayments(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final result = await remoteDataSource.getTodayPayments(teacherId);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
