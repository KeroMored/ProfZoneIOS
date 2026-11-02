import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'payment_method.dart';

class UnlockRecordModel extends Equatable {
  final String id;
  final String teacherId;
  final String playlistId;
  final String studentId;
  final DateTime unlockedAt;
  final PaymentMethod paymentMethod;
  final String? notes;

  const UnlockRecordModel({
    required this.id,
    required this.teacherId,
    required this.playlistId,
    required this.studentId,
    required this.unlockedAt,
    required this.paymentMethod,
    this.notes,
  });

  factory UnlockRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UnlockRecordModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      playlistId: data['playlistId'] as String,
      studentId: data['studentId'] as String,
      unlockedAt: (data['unlockedAt'] as Timestamp).toDate(),
      paymentMethod: PaymentMethodExtension.fromFirestore(
        data['paymentMethod'] as String,
      ),
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'playlistId': playlistId,
      'studentId': studentId,
      'unlockedAt': Timestamp.fromDate(unlockedAt),
      'paymentMethod': paymentMethod.toFirestore(),
      'notes': notes,
    };
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        playlistId,
        studentId,
        unlockedAt,
        paymentMethod,
        notes,
      ];
}
