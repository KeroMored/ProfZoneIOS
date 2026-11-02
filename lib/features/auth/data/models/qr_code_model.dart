import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum QRCodeType { studentLogin, attendance }

enum QRCodeStatus { active, expired, used }

class QRCodeModel extends Equatable {
  final String id;
  final String studentId;
  final String qrData;
  final QRCodeType type;
  final QRCodeStatus status;
  final DateTime generatedAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;
  final String? usedByDeviceId;

  const QRCodeModel({
    required this.id,
    required this.studentId,
    required this.qrData,
    required this.type,
    this.status = QRCodeStatus.active,
    required this.generatedAt,
    this.expiresAt,
    this.usedAt,
    this.usedByDeviceId,
  });

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  bool get isValid {
    return status == QRCodeStatus.active && !isExpired;
  }

  factory QRCodeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QRCodeModel(
      id: doc.id,
      studentId: data['studentId'] as String,
      qrData: data['qrData'] as String,
      type: _typeFromString(data['type'] as String),
      status: _statusFromString(data['status'] as String? ?? 'active'),
      generatedAt: (data['generatedAt'] as Timestamp).toDate(),
      expiresAt: data['expiresAt'] != null
          ? (data['expiresAt'] as Timestamp).toDate()
          : null,
      usedAt: data['usedAt'] != null
          ? (data['usedAt'] as Timestamp).toDate()
          : null,
      usedByDeviceId: data['usedByDeviceId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'qrData': qrData,
      'type': type.name,
      'status': status.name,
      'generatedAt': Timestamp.fromDate(generatedAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'usedAt': usedAt != null ? Timestamp.fromDate(usedAt!) : null,
      'usedByDeviceId': usedByDeviceId,
    };
  }

  static QRCodeType _typeFromString(String type) {
    switch (type.toLowerCase()) {
      case 'studentlogin':
        return QRCodeType.studentLogin;
      case 'attendance':
        return QRCodeType.attendance;
      default:
        return QRCodeType.studentLogin;
    }
  }

  static QRCodeStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return QRCodeStatus.active;
      case 'expired':
        return QRCodeStatus.expired;
      case 'used':
        return QRCodeStatus.used;
      default:
        return QRCodeStatus.active;
    }
  }

  QRCodeModel copyWith({
    String? id,
    String? studentId,
    String? qrData,
    QRCodeType? type,
    QRCodeStatus? status,
    DateTime? generatedAt,
    DateTime? expiresAt,
    DateTime? usedAt,
    String? usedByDeviceId,
  }) {
    return QRCodeModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      qrData: qrData ?? this.qrData,
      type: type ?? this.type,
      status: status ?? this.status,
      generatedAt: generatedAt ?? this.generatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      usedAt: usedAt ?? this.usedAt,
      usedByDeviceId: usedByDeviceId ?? this.usedByDeviceId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studentId,
        qrData,
        type,
        status,
        generatedAt,
        expiresAt,
        usedAt,
        usedByDeviceId,
      ];
}

class DeviceBindingModel extends Equatable {
  final String studentId;
  final String deviceId;
  final String deviceName;
  final String deviceModel;
  final String platform;
  final DateTime boundAt;
  final DateTime? lastLoginAt;
  final bool isActive;

  const DeviceBindingModel({
    required this.studentId,
    required this.deviceId,
    required this.deviceName,
    required this.deviceModel,
    required this.platform,
    required this.boundAt,
    this.lastLoginAt,
    this.isActive = true,
  });

  factory DeviceBindingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DeviceBindingModel(
      studentId: data['studentId'] as String,
      deviceId: data['deviceId'] as String,
      deviceName: data['deviceName'] as String,
      deviceModel: data['deviceModel'] as String,
      platform: data['platform'] as String,
      boundAt: (data['boundAt'] as Timestamp).toDate(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'deviceId': deviceId,
      'deviceName': deviceName,
      'deviceModel': deviceModel,
      'platform': platform,
      'boundAt': Timestamp.fromDate(boundAt),
      'lastLoginAt':
          lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'isActive': isActive,
    };
  }

  @override
  List<Object?> get props => [
        studentId,
        deviceId,
        deviceName,
        deviceModel,
        platform,
        boundAt,
        lastLoginAt,
        isActive,
      ];
}
