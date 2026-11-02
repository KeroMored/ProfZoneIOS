import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum PaymentStatus { paid, pending, cancelled }

class PaymentModel extends Equatable {
  final String id;
  final String teacherId;
  final String studentId;
  final String studentName;
  final String studentCode;
  final String? sessionId;
  final String? groupId;
  final String? groupName;
  final String paymentTypeId;
  final String paymentTypeName;
  final String title;
  final double amount;
  final double discount;
  final double finalAmount;
  final PaymentStatus status;
  final String? notes;
  final DateTime dueDate;
  final DateTime? paidDate;
  final String? paidBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PaymentModel({
    required this.id,
    required this.teacherId,
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    this.sessionId,
    this.groupId,
    this.groupName,
    required this.paymentTypeId,
    required this.paymentTypeName,
    required this.title,
    required this.amount,
    this.discount = 0.0,
    required this.finalAmount,
    this.status = PaymentStatus.pending,
    this.notes,
    required this.dueDate,
    this.paidDate,
    this.paidBy,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPaid => status == PaymentStatus.paid;
  bool get isPending => status == PaymentStatus.pending;
  bool get isCancelled => status == PaymentStatus.cancelled;
  bool get isOverdue =>
      isPending && dueDate.isBefore(DateTime.now().subtract(const Duration(days: 1)));

  factory PaymentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      studentId: data['studentId'] as String,
      studentName: data['studentName'] as String,
      studentCode: data['studentCode'] as String,
      sessionId: data['sessionId'] as String?,
      groupId: data['groupId'] as String?,
      groupName: data['groupName'] as String?,
      paymentTypeId: data['paymentTypeId'] as String,
      paymentTypeName: data['paymentTypeName'] as String,
      title: data['title'] as String,
      amount: (data['amount'] as num).toDouble(),
      discount: (data['discount'] as num?)?.toDouble() ?? 0.0,
      finalAmount: (data['finalAmount'] as num).toDouble(),
      status: _statusFromString(data['status'] as String),
      notes: data['notes'] as String?,
      dueDate: (data['dueDate'] as Timestamp).toDate(),
      paidDate: data['paidDate'] != null
          ? (data['paidDate'] as Timestamp).toDate()
          : null,
      paidBy: data['paidBy'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'studentId': studentId,
      'studentName': studentName,
      'studentCode': studentCode,
      'sessionId': sessionId,
      'groupId': groupId,
      'groupName': groupName,
      'paymentTypeId': paymentTypeId,
      'paymentTypeName': paymentTypeName,
      'title': title,
      'amount': amount,
      'discount': discount,
      'finalAmount': finalAmount,
      'status': status.name,
      'notes': notes,
      'dueDate': Timestamp.fromDate(dueDate),
      'paidDate': paidDate != null ? Timestamp.fromDate(paidDate!) : null,
      'paidBy': paidBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static PaymentStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return PaymentStatus.paid;
      case 'pending':
        return PaymentStatus.pending;
      case 'cancelled':
        return PaymentStatus.cancelled;
      default:
        return PaymentStatus.pending;
    }
  }

  PaymentModel copyWith({
    String? id,
    String? teacherId,
    String? studentId,
    String? studentName,
    String? studentCode,
    String? sessionId,
    String? groupId,
    String? groupName,
    String? paymentTypeId,
    String? paymentTypeName,
    String? title,
    double? amount,
    double? discount,
    double? finalAmount,
    PaymentStatus? status,
    String? notes,
    DateTime? dueDate,
    DateTime? paidDate,
    String? paidBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentCode: studentCode ?? this.studentCode,
      sessionId: sessionId ?? this.sessionId,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      paymentTypeId: paymentTypeId ?? this.paymentTypeId,
      paymentTypeName: paymentTypeName ?? this.paymentTypeName,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      discount: discount ?? this.discount,
      finalAmount: finalAmount ?? this.finalAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      paidBy: paidBy ?? this.paidBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        studentId,
        paymentTypeId,
        title,
        amount,
        discount,
        finalAmount,
        status,
        dueDate,
        paidDate,
        updatedAt,
      ];
}
