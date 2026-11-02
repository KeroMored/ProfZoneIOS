import 'package:equatable/equatable.dart';

import '../../data/models/payment_ledger_model.dart';
import '../../data/models/payment_model.dart';
import '../../data/models/payment_type_model.dart';

abstract class PaymentsState extends Equatable {
  const PaymentsState();

  @override
  List<Object?> get props => [];
}

class PaymentsInitial extends PaymentsState {}

class PaymentsLoading extends PaymentsState {}

// Payment Types States
class PaymentTypesLoaded extends PaymentsState {
  final List<PaymentTypeModel> paymentTypes;

  const PaymentTypesLoaded(this.paymentTypes);

  @override
  List<Object?> get props => [paymentTypes];
}

class PaymentTypeCreated extends PaymentsState {
  final PaymentTypeModel paymentType;

  const PaymentTypeCreated(this.paymentType);

  @override
  List<Object?> get props => [paymentType];
}

// Payments States
class PaymentsLoaded extends PaymentsState {
  final List<PaymentModel> payments;

  const PaymentsLoaded(this.payments);

  @override
  List<Object?> get props => [payments];
}

class PaymentCreated extends PaymentsState {
  final PaymentModel payment;

  const PaymentCreated(this.payment);

  @override
  List<Object?> get props => [payment];
}

class PaymentUpdated extends PaymentsState {}

class PaymentDeleted extends PaymentsState {}

// Payment Actions States
class PaymentMarkedAsPaid extends PaymentsState {}

class PaymentMarkedAsPending extends PaymentsState {}

class PaymentMarkedAsCancelled extends PaymentsState {}

// Statistics States
class PaymentStatsLoaded extends PaymentsState {
  final Map<String, dynamic> stats;

  const PaymentStatsLoaded(this.stats);

  @override
  List<Object?> get props => [stats];
}

class PaymentLedgerLoaded extends PaymentsState {
  final PaymentLedgerModel ledger;
  final List<PaymentModel> paymentHistory;

  const PaymentLedgerLoaded(this.ledger, this.paymentHistory);

  @override
  List<Object?> get props => [ledger, paymentHistory];
}

// Dashboard States
class DashboardStatsLoaded extends PaymentsState {
  final Map<String, dynamic> stats;
  final List<PaymentModel> overduePayments;
  final List<PaymentModel> todayPayments;

  const DashboardStatsLoaded({
    required this.stats,
    required this.overduePayments,
    required this.todayPayments,
  });

  @override
  List<Object?> get props => [stats, overduePayments, todayPayments];
}

// Error State
class PaymentsError extends PaymentsState {
  final String message;

  const PaymentsError(this.message);

  @override
  List<Object?> get props => [message];
}
