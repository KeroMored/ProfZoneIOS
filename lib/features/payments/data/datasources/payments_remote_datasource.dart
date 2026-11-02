import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/payment_ledger_model.dart';
import '../models/payment_model.dart';
import '../models/payment_type_model.dart';

abstract class PaymentsRemoteDataSource {
  // Payment Types
  Future<PaymentTypeModel> createPaymentType(PaymentTypeModel paymentType);
  Future<void> updatePaymentType(PaymentTypeModel paymentType);
  Future<void> deletePaymentType(String paymentTypeId);
  Future<List<PaymentTypeModel>> getPaymentTypes(String teacherId);
  Future<PaymentTypeModel?> getPaymentType(String paymentTypeId);

  // Payments
  Future<PaymentModel> createPayment(PaymentModel payment);
  Future<void> updatePayment(PaymentModel payment);
  Future<void> deletePayment(String paymentId);
  Future<PaymentModel?> getPayment(String paymentId);
  Future<List<PaymentModel>> getPayments({
    required String teacherId,
    String? studentId,
    String? groupId,
    String? sessionId,
    PaymentStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  });

  // Payment Actions
  Future<void> markAsPaid(String paymentId, String paidBy);
  Future<void> markAsPending(String paymentId);
  Future<void> markAsCancelled(String paymentId);

  // Statistics
  Future<Map<String, dynamic>> getTeacherPaymentStats({
    required String teacherId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Map<String, dynamic>> getStudentPaymentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<PaymentLedgerModel> getStudentLedger({
    required String teacherId,
    required String studentId,
  });

  Future<List<PaymentModel>> getOverduePayments(String teacherId);
  Future<List<PaymentModel>> getTodayPayments(String teacherId);
}

class PaymentsRemoteDataSourceImpl implements PaymentsRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  PaymentsRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  // ============ PAYMENT TYPES ============

  @override
  Future<PaymentTypeModel> createPaymentType(
    PaymentTypeModel paymentType,
  ) async {
    try {
      final docRef = firestore.collection('payment_types').doc(paymentType.id);
      await docRef.set(paymentType.toFirestore());

      final doc = await docRef.get();
      return PaymentTypeModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updatePaymentType(PaymentTypeModel paymentType) async {
    try {
      await firestore
          .collection('payment_types')
          .doc(paymentType.id)
          .update(paymentType.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deletePaymentType(String paymentTypeId) async {
    try {
      await firestore.collection('payment_types').doc(paymentTypeId).delete();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<PaymentTypeModel>> getPaymentTypes(String teacherId) async {
    try {
      final snapshot = await firestore
          .collection('payment_types')
          .where('teacherId', isEqualTo: teacherId)
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => PaymentTypeModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<PaymentTypeModel?> getPaymentType(String paymentTypeId) async {
    try {
      final doc =
          await firestore.collection('payment_types').doc(paymentTypeId).get();

      if (!doc.exists) return null;

      return PaymentTypeModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  // ============ PAYMENTS ============

  @override
  Future<PaymentModel> createPayment(PaymentModel payment) async {
    try {
      final docRef = firestore.collection('payments').doc(payment.id);
      await docRef.set(payment.toFirestore());

      final doc = await docRef.get();
      return PaymentModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updatePayment(PaymentModel payment) async {
    try {
      await firestore
          .collection('payments')
          .doc(payment.id)
          .update(payment.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deletePayment(String paymentId) async {
    try {
      await firestore.collection('payments').doc(paymentId).delete();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<PaymentModel?> getPayment(String paymentId) async {
    try {
      final doc = await firestore.collection('payments').doc(paymentId).get();

      if (!doc.exists) return null;

      return PaymentModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<PaymentModel>> getPayments({
    required String teacherId,
    String? studentId,
    String? groupId,
    String? sessionId,
    PaymentStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    try {
      Query query = firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId);

      if (studentId != null) {
        query = query.where('studentId', isEqualTo: studentId);
      }

      if (groupId != null) {
        query = query.where('groupId', isEqualTo: groupId);
      }

      if (sessionId != null) {
        query = query.where('sessionId', isEqualTo: sessionId);
      }

      if (status != null) {
        query = query.where('status', isEqualTo: status.name);
      }

      if (startDate != null) {
        query = query.where(
          'dueDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'dueDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      query = query.orderBy('dueDate', descending: true).limit(limit);

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => PaymentModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  // ============ PAYMENT ACTIONS ============

  @override
  Future<void> markAsPaid(String paymentId, String paidBy) async {
    try {
      await firestore.collection('payments').doc(paymentId).update({
        'status': PaymentStatus.paid.name,
        'paidDate': FieldValue.serverTimestamp(),
        'paidBy': paidBy,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> markAsPending(String paymentId) async {
    try {
      await firestore.collection('payments').doc(paymentId).update({
        'status': PaymentStatus.pending.name,
        'paidDate': null,
        'paidBy': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> markAsCancelled(String paymentId) async {
    try {
      await firestore.collection('payments').doc(paymentId).update({
        'status': PaymentStatus.cancelled.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // ============ STATISTICS ============

  @override
  Future<Map<String, dynamic>> getTeacherPaymentStats({
    required String teacherId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId);

      if (startDate != null) {
        query = query.where(
          'dueDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'dueDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.get();

      double totalAmount = 0.0;
      double totalPaid = 0.0;
      double totalPending = 0.0;
      double totalDiscount = 0.0;
      int totalPayments = snapshot.docs.length;
      int paidPayments = 0;
      int pendingPayments = 0;
      int overduePayments = 0;

      final now = DateTime.now();

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final amount = (data['finalAmount'] as num).toDouble();
        final discount = (data['discount'] as num?)?.toDouble() ?? 0.0;
        final status = data['status'] as String;
        final dueDate = (data['dueDate'] as Timestamp).toDate();

        totalAmount += amount;
        totalDiscount += discount;

        if (status == 'paid') {
          totalPaid += amount;
          paidPayments++;
        } else if (status == 'pending') {
          totalPending += amount;
          pendingPayments++;

          if (dueDate.isBefore(now.subtract(const Duration(days: 1)))) {
            overduePayments++;
          }
        }
      }

      final outstandingBalance = totalPending;

      return {
        'totalAmount': totalAmount,
        'totalPaid': totalPaid,
        'totalPending': totalPending,
        'totalDiscount': totalDiscount,
        'outstandingBalance': outstandingBalance,
        'totalPayments': totalPayments,
        'paidPayments': paidPayments,
        'pendingPayments': pendingPayments,
        'overduePayments': overduePayments,
      };
    } catch (e) {
      return _emptyStats();
    }
  }

  @override
  Future<Map<String, dynamic>> getStudentPaymentStats({
    required String teacherId,
    required String studentId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId)
          .where('studentId', isEqualTo: studentId);

      if (startDate != null) {
        query = query.where(
          'dueDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'dueDate',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.get();

      double totalAmount = 0.0;
      double totalPaid = 0.0;
      double totalPending = 0.0;
      double totalDiscount = 0.0;
      int totalPayments = snapshot.docs.length;
      int paidPayments = 0;
      int pendingPayments = 0;
      int overduePayments = 0;

      final now = DateTime.now();

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final amount = (data['finalAmount'] as num).toDouble();
        final discount = (data['discount'] as num?)?.toDouble() ?? 0.0;
        final status = data['status'] as String;
        final dueDate = (data['dueDate'] as Timestamp).toDate();

        totalAmount += amount;
        totalDiscount += discount;

        if (status == 'paid') {
          totalPaid += amount;
          paidPayments++;
        } else if (status == 'pending') {
          totalPending += amount;
          pendingPayments++;

          if (dueDate.isBefore(now.subtract(const Duration(days: 1)))) {
            overduePayments++;
          }
        }
      }

      return {
        'totalAmount': totalAmount,
        'totalPaid': totalPaid,
        'totalPending': totalPending,
        'totalDiscount': totalDiscount,
        'outstandingBalance': totalPending,
        'totalPayments': totalPayments,
        'paidPayments': paidPayments,
        'pendingPayments': pendingPayments,
        'overduePayments': overduePayments,
      };
    } catch (e) {
      return _emptyStats();
    }
  }

  @override
  Future<PaymentLedgerModel> getStudentLedger({
    required String teacherId,
    required String studentId,
  }) async {
    try {
      final snapshot = await firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId)
          .where('studentId', isEqualTo: studentId)
          .orderBy('dueDate', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return PaymentLedgerModel(
          studentId: studentId,
          studentName: '',
          studentCode: '',
          teacherId: teacherId,
        );
      }

      final firstDoc = snapshot.docs.first.data();
      final studentName = firstDoc['studentName'] as String;
      final studentCode = firstDoc['studentCode'] as String;

      double totalAmount = 0.0;
      double totalPaid = 0.0;
      double totalPending = 0.0;
      double totalDiscount = 0.0;
      int totalPayments = snapshot.docs.length;
      int paidPayments = 0;
      int pendingPayments = 0;
      int overduePayments = 0;
      DateTime? lastPaymentDate;
      DateTime? nextDueDate;

      final now = DateTime.now();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['finalAmount'] as num).toDouble();
        final discount = (data['discount'] as num?)?.toDouble() ?? 0.0;
        final status = data['status'] as String;
        final dueDate = (data['dueDate'] as Timestamp).toDate();

        totalAmount += amount;
        totalDiscount += discount;

        if (status == 'paid') {
          totalPaid += amount;
          paidPayments++;

          final paidDate = data['paidDate'] != null
              ? (data['paidDate'] as Timestamp).toDate()
              : null;

          if (paidDate != null &&
              (lastPaymentDate == null || paidDate.isAfter(lastPaymentDate))) {
            lastPaymentDate = paidDate;
          }
        } else if (status == 'pending') {
          totalPending += amount;
          pendingPayments++;

          if (dueDate.isBefore(now.subtract(const Duration(days: 1)))) {
            overduePayments++;
          }

          if (nextDueDate == null || dueDate.isBefore(nextDueDate)) {
            nextDueDate = dueDate;
          }
        }
      }

      return PaymentLedgerModel(
        studentId: studentId,
        studentName: studentName,
        studentCode: studentCode,
        teacherId: teacherId,
        totalAmount: totalAmount,
        totalPaid: totalPaid,
        totalPending: totalPending,
        totalDiscount: totalDiscount,
        outstandingBalance: totalPending,
        totalPayments: totalPayments,
        paidPayments: paidPayments,
        pendingPayments: pendingPayments,
        overduePayments: overduePayments,
        lastPaymentDate: lastPaymentDate,
        nextDueDate: nextDueDate,
      );
    } catch (e) {
      return PaymentLedgerModel(
        studentId: studentId,
        studentName: '',
        studentCode: '',
        teacherId: teacherId,
      );
    }
  }

  @override
  Future<List<PaymentModel>> getOverduePayments(String teacherId) async {
    try {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      final snapshot = await firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId)
          .where('status', isEqualTo: PaymentStatus.pending.name)
          .where('dueDate', isLessThan: Timestamp.fromDate(yesterday))
          .orderBy('dueDate')
          .get();

      return snapshot.docs
          .map((doc) => PaymentModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<PaymentModel>> getTodayPayments(String teacherId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId)
          .where('status', isEqualTo: PaymentStatus.paid.name)
          .where('paidDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('paidDate', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      return snapshot.docs
          .map((doc) => PaymentModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ============ HELPERS ============

  Map<String, dynamic> _emptyStats() {
    return {
      'totalAmount': 0.0,
      'totalPaid': 0.0,
      'totalPending': 0.0,
      'totalDiscount': 0.0,
      'outstandingBalance': 0.0,
      'totalPayments': 0,
      'paidPayments': 0,
      'pendingPayments': 0,
      'overduePayments': 0,
    };
  }
}
