import 'package:equatable/equatable.dart';

class PaymentLedgerModel extends Equatable {
  final String studentId;
  final String studentName;
  final String studentCode;
  final String teacherId;
  final double totalAmount;
  final double totalPaid;
  final double totalPending;
  final double totalDiscount;
  final double outstandingBalance;
  final int totalPayments;
  final int paidPayments;
  final int pendingPayments;
  final int overduePayments;
  final DateTime? lastPaymentDate;
  final DateTime? nextDueDate;

  const PaymentLedgerModel({
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.teacherId,
    this.totalAmount = 0.0,
    this.totalPaid = 0.0,
    this.totalPending = 0.0,
    this.totalDiscount = 0.0,
    this.outstandingBalance = 0.0,
    this.totalPayments = 0,
    this.paidPayments = 0,
    this.pendingPayments = 0,
    this.overduePayments = 0,
    this.lastPaymentDate,
    this.nextDueDate,
  });

  double get paymentRate {
    if (totalPayments == 0) return 0.0;
    return (paidPayments / totalPayments) * 100;
  }

  bool get hasOverdue => overduePayments > 0;
  bool get isFullyPaid => outstandingBalance == 0 && pendingPayments == 0;

  @override
  List<Object?> get props => [
        studentId,
        teacherId,
        totalAmount,
        totalPaid,
        totalPending,
        outstandingBalance,
        totalPayments,
        paidPayments,
        pendingPayments,
        overduePayments,
      ];
}
