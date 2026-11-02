import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// حالة الاشتراك
enum SubscriptionStatus {
  pending,    // في انتظار موافقة المدرس
  active,     // مفعّل ويعمل
  disabled,   // تم إيقافه من المدرس
  rejected,   // رفضه المدرس
}

extension SubscriptionStatusExtension on SubscriptionStatus {
  String get name {
    switch (this) {
      case SubscriptionStatus.pending:
        return 'pending';
      case SubscriptionStatus.active:
        return 'active';
      case SubscriptionStatus.disabled:
        return 'disabled';
      case SubscriptionStatus.rejected:
        return 'rejected';
    }
  }

  String get displayName {
    switch (this) {
      case SubscriptionStatus.pending:
        return 'قيد المراجعة';
      case SubscriptionStatus.active:
        return 'نشط';
      case SubscriptionStatus.disabled:
        return 'موقوف';
      case SubscriptionStatus.rejected:
        return 'مرفوض';
    }
  }

  static SubscriptionStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return SubscriptionStatus.pending;
      case 'active':
        return SubscriptionStatus.active;
      case 'disabled':
        return SubscriptionStatus.disabled;
      case 'rejected':
        return SubscriptionStatus.rejected;
      default:
        return SubscriptionStatus.pending;
    }
  }
}

/// نموذج اشتراك البلاي ليست
class PlaylistSubscriptionModel extends Equatable {
  final String id;
  final String teacherId;
  final String playlistId;
  final String playlistTitle;
  final double price;

  // معلومات المشترك
  final String subscriberName;
  final String subscriberPhone;

  // معلومات الدفع
  final String paymentReceiptUrl;
  final DateTime submittedAt;

  // كود التفعيل
  final String? activationCode; // null حتى يوافق المدرس
  final DateTime? approvedAt;
  final String? deviceId;
  final String? deviceModel;
  final String? deviceOS;
  final DateTime? activatedAt;

  // الحالة
  final SubscriptionStatus status;
  final bool isActive;

  // Rate limiting
  final int failedAttempts;
  final DateTime? lockedUntil;

  // ملاحظات المدرس
  final String? teacherNotes;

  const PlaylistSubscriptionModel({
    required this.id,
    required this.teacherId,
    required this.playlistId,
    required this.playlistTitle,
    required this.price,
    required this.subscriberName,
    required this.subscriberPhone,
    required this.paymentReceiptUrl,
    required this.submittedAt,
    this.activationCode,
    this.approvedAt,
    this.deviceId,
    this.deviceModel,
    this.deviceOS,
    this.activatedAt,
    this.status = SubscriptionStatus.pending,
    this.isActive = false,
    this.failedAttempts = 0,
    this.lockedUntil,
    this.teacherNotes,
  });

  factory PlaylistSubscriptionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PlaylistSubscriptionModel(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      playlistId: data['playlistId'] as String,
      playlistTitle: data['playlistTitle'] as String,
      price: (data['price'] as num).toDouble(),
      subscriberName: data['subscriberName'] as String,
      subscriberPhone: data['subscriberPhone'] as String,
      paymentReceiptUrl: data['paymentReceiptUrl'] as String,
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      activationCode: data['activationCode'] as String?,
      approvedAt: data['approvedAt'] != null
          ? (data['approvedAt'] as Timestamp).toDate()
          : null,
      deviceId: data['deviceId'] as String?,
      deviceModel: data['deviceModel'] as String?,
      deviceOS: data['deviceOS'] as String?,
      activatedAt: data['activatedAt'] != null
          ? (data['activatedAt'] as Timestamp).toDate()
          : null,
      status: SubscriptionStatusExtension.fromString(
        data['status'] as String? ?? 'pending',
      ),
      isActive: data['isActive'] as bool? ?? false,
      failedAttempts: data['failedAttempts'] as int? ?? 0,
      lockedUntil: data['lockedUntil'] != null
          ? (data['lockedUntil'] as Timestamp).toDate()
          : null,
      teacherNotes: data['teacherNotes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'playlistId': playlistId,
      'playlistTitle': playlistTitle,
      'price': price,
      'subscriberName': subscriberName,
      'subscriberPhone': subscriberPhone,
      'paymentReceiptUrl': paymentReceiptUrl,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'activationCode': activationCode,
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'deviceId': deviceId,
      'deviceModel': deviceModel,
      'deviceOS': deviceOS,
      'activatedAt': activatedAt != null ? Timestamp.fromDate(activatedAt!) : null,
      'status': status.name,
      'isActive': isActive,
      'failedAttempts': failedAttempts,
      'lockedUntil': lockedUntil != null ? Timestamp.fromDate(lockedUntil!) : null,
      'teacherNotes': teacherNotes,
    };
  }

  PlaylistSubscriptionModel copyWith({
    String? id,
    String? teacherId,
    String? playlistId,
    String? playlistTitle,
    double? price,
    String? subscriberName,
    String? subscriberPhone,
    String? paymentReceiptUrl,
    DateTime? submittedAt,
    String? activationCode,
    DateTime? approvedAt,
    String? deviceId,
    String? deviceModel,
    String? deviceOS,
    DateTime? activatedAt,
    SubscriptionStatus? status,
    bool? isActive,
    int? failedAttempts,
    DateTime? lockedUntil,
    String? teacherNotes,
  }) {
    return PlaylistSubscriptionModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      playlistId: playlistId ?? this.playlistId,
      playlistTitle: playlistTitle ?? this.playlistTitle,
      price: price ?? this.price,
      subscriberName: subscriberName ?? this.subscriberName,
      subscriberPhone: subscriberPhone ?? this.subscriberPhone,
      paymentReceiptUrl: paymentReceiptUrl ?? this.paymentReceiptUrl,
      submittedAt: submittedAt ?? this.submittedAt,
      activationCode: activationCode ?? this.activationCode,
      approvedAt: approvedAt ?? this.approvedAt,
      deviceId: deviceId ?? this.deviceId,
      deviceModel: deviceModel ?? this.deviceModel,
      deviceOS: deviceOS ?? this.deviceOS,
      activatedAt: activatedAt ?? this.activatedAt,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      teacherNotes: teacherNotes ?? this.teacherNotes,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        playlistId,
        playlistTitle,
        price,
        subscriberName,
        subscriberPhone,
        paymentReceiptUrl,
        submittedAt,
        activationCode,
        approvedAt,
        deviceId,
        deviceModel,
        deviceOS,
        activatedAt,
        status,
        isActive,
        failedAttempts,
        lockedUntil,
        teacherNotes,
      ];
}
