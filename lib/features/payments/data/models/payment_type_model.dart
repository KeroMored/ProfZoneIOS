import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class PaymentTypeModel extends Equatable {
  final String id;
  final String teacherId;
  final String name;
  final String? description;
  final double defaultAmount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PaymentTypeModel({
    required this.id,
    required this.teacherId,
    required this.name,
    this.description,
    required this.defaultAmount,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentTypeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentTypeModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      name: data['name'] as String,
      description: data['description'] as String?,
      defaultAmount: (data['defaultAmount'] as num).toDouble(),
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'name': name,
      'description': description,
      'defaultAmount': defaultAmount,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  PaymentTypeModel copyWith({
    String? id,
    String? teacherId,
    String? name,
    String? description,
    double? defaultAmount,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentTypeModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      name: name ?? this.name,
      description: description ?? this.description,
      defaultAmount: defaultAmount ?? this.defaultAmount,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        name,
        description,
        defaultAmount,
        isActive,
        updatedAt,
      ];
}
