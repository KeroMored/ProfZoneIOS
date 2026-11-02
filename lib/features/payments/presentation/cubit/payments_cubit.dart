import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/payment_model.dart';
import '../../data/models/payment_type_model.dart';
import '../../data/repositories/payments_repository_impl.dart';
import 'payments_state.dart';

class PaymentsCubit extends Cubit<PaymentsState> {
  final PaymentsRepository repository;
  final Uuid uuid;

  String? _currentTeacherId;

  PaymentsCubit({
    required this.repository,
    required this.uuid,
  }) : super(PaymentsInitial());

  // ============ PAYMENT TYPES ============

  Future<void> loadPaymentTypes(String teacherId) async {
    emit(PaymentsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getPaymentTypes(teacherId);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (paymentTypes) => emit(PaymentTypesLoaded(paymentTypes)),
    );
  }

  Future<void> createPaymentType({
    required String teacherId,
    required String name,
    String? description,
    required double defaultAmount,
  }) async {
    final paymentType = PaymentTypeModel(
      id: uuid.v4(),
      teacherId: teacherId,
      name: name,
      description: description,
      defaultAmount: defaultAmount,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final result = await repository.createPaymentType(paymentType);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (created) {
        emit(PaymentTypeCreated(created));
        loadPaymentTypes(teacherId);
      },
    );
  }

  Future<void> updatePaymentType(PaymentTypeModel paymentType) async {
    final result = await repository.updatePaymentType(paymentType);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        if (_currentTeacherId != null) {
          loadPaymentTypes(_currentTeacherId!);
        }
      },
    );
  }

  Future<void> deletePaymentType(String paymentTypeId) async {
    final result = await repository.deletePaymentType(paymentTypeId);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        if (_currentTeacherId != null) {
          loadPaymentTypes(_currentTeacherId!);
        }
      },
    );
  }

  // ============ PAYMENTS ============

  Future<void> loadPayments({
    required String teacherId,
    String? studentId,
    String? groupId,
    String? sessionId,
    PaymentStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(PaymentsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getPayments(
      teacherId: teacherId,
      studentId: studentId,
      groupId: groupId,
      sessionId: sessionId,
      status: status,
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (payments) => emit(PaymentsLoaded(payments)),
    );
  }

  Future<void> loadPaymentsByStudent(String teacherId, String studentId) async {
    emit(PaymentsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getPayments(
      teacherId: teacherId,
      studentId: studentId,
    );

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (payments) => emit(PaymentsLoaded(payments)),
    );
  }

  Future<void> createPayment({
    required String teacherId,
    required String studentId,
    required String studentName,
    required String studentCode,
    String? sessionId,
    String? groupId,
    String? groupName,
    required String paymentTypeId,
    required String paymentTypeName,
    required String title,
    required double amount,
    double discount = 0.0,
    required DateTime dueDate,
    String? notes,
  }) async {
    final finalAmount = amount - discount;

    final payment = PaymentModel(
      id: uuid.v4(),
      teacherId: teacherId,
      studentId: studentId,
      studentName: studentName,
      studentCode: studentCode,
      sessionId: sessionId,
      groupId: groupId,
      groupName: groupName,
      paymentTypeId: paymentTypeId,
      paymentTypeName: paymentTypeName,
      title: title,
      amount: amount,
      discount: discount,
      finalAmount: finalAmount,
      dueDate: dueDate,
      notes: notes,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final result = await repository.createPayment(payment);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (created) {
        emit(PaymentCreated(created));
        loadPayments(teacherId: teacherId);
      },
    );
  }

  Future<void> updatePayment(PaymentModel payment) async {
    final result = await repository.updatePayment(payment);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        emit(PaymentUpdated());
        if (_currentTeacherId != null) {
          loadPayments(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  Future<void> deletePayment(String paymentId) async {
    final result = await repository.deletePayment(paymentId);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        emit(PaymentDeleted());
        if (_currentTeacherId != null) {
          loadPayments(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  // ============ PAYMENT ACTIONS ============

  Future<void> markAsPaid(String paymentId, String paidBy) async {
    final result = await repository.markAsPaid(paymentId, paidBy);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        emit(PaymentMarkedAsPaid());
        if (_currentTeacherId != null) {
          loadPayments(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  Future<void> markAsPending(String paymentId) async {
    final result = await repository.markAsPending(paymentId);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        emit(PaymentMarkedAsPending());
        if (_currentTeacherId != null) {
          loadPayments(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  Future<void> markAsCancelled(String paymentId) async {
    final result = await repository.markAsCancelled(paymentId);

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (_) {
        emit(PaymentMarkedAsCancelled());
        if (_currentTeacherId != null) {
          loadPayments(teacherId: _currentTeacherId!);
        }
      },
    );
  }

  // ============ STATISTICS ============

  Future<void> loadTeacherStats({
    required String teacherId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(PaymentsLoading());

    final result = await repository.getTeacherPaymentStats(
      teacherId: teacherId,
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (stats) => emit(PaymentStatsLoaded(stats)),
    );
  }

  Future<void> loadStudentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(PaymentsLoading());

    final result = await repository.getStudentPaymentStats(
      teacherId: teacherId,
      studentId: studentId,
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (stats) => emit(PaymentStatsLoaded(stats)),
    );
  }

  Future<void> loadStudentLedger({
    required String teacherId,
    required String studentId,
  }) async {
    emit(PaymentsLoading());

    final ledgerResult = await repository.getStudentLedger(
      teacherId: teacherId,
      studentId: studentId,
    );

    final paymentsResult = await repository.getPayments(
      teacherId: teacherId,
      studentId: studentId,
    );

    ledgerResult.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (ledger) {
        paymentsResult.fold(
          (failure) => emit(PaymentsError(failure.message)),
          (payments) => emit(PaymentLedgerLoaded(ledger, payments)),
        );
      },
    );
  }

  // ============ DASHBOARD ============

  Future<void> loadDashboardStats(String teacherId) async {
    emit(PaymentsLoading());

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    final statsResult = await repository.getTeacherPaymentStats(
      teacherId: teacherId,
      startDate: startOfMonth,
    );

    final overdueResult = await repository.getOverduePayments(teacherId);
    final todayResult = await repository.getTodayPayments(teacherId);

    statsResult.fold(
      (failure) => emit(PaymentsError(failure.message)),
      (stats) {
        overdueResult.fold(
          (failure) => emit(PaymentsError(failure.message)),
          (overduePayments) {
            todayResult.fold(
              (failure) => emit(PaymentsError(failure.message)),
              (todayPayments) => emit(DashboardStatsLoaded(
                stats: stats,
                overduePayments: overduePayments,
                todayPayments: todayPayments,
              )),
            );
          },
        );
      },
    );
  }

  // ============ HELPERS ============

  void refresh() {
    if (_currentTeacherId != null) {
      loadPayments(teacherId: _currentTeacherId!);
    }
  }
}
