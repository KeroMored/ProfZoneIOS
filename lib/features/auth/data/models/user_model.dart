import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum UserRole { admin, teacher, student }

class UserModel extends Equatable {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String? studentCode;
  final String? deviceId;
  final bool rememberDevice;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  
  // Payment numbers for teachers (optional)
  final String? instapayNumber;
  final String? orangeCashNumber;
  final String? vodafoneCashNumber;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phoneNumber,
    this.profileImageUrl,
    this.studentCode,
    this.deviceId,
    this.rememberDevice = false,
    this.lastLoginAt,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.instapayNumber,
    this.orangeCashNumber,
    this.vodafoneCashNumber,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      email: data['email'] as String,
      name: data['name'] as String,
      role: _roleFromString(data['role'] as String),
      phoneNumber: data['phoneNumber'] as String?,
      profileImageUrl: data['profileImageUrl'] as String?,
      studentCode: data['studentCode'] as String?,
      deviceId: data['deviceId'] as String?,
      rememberDevice: data['rememberDevice'] as bool? ?? false,
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] as bool? ?? true,
      instapayNumber: data['instapayNumber'] as String?,
      orangeCashNumber: data['orangeCashNumber'] as String?,
      vodafoneCashNumber: data['vodafoneCashNumber'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'role': role.name,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'studentCode': studentCode,
      'deviceId': deviceId,
      'rememberDevice': rememberDevice,
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'instapayNumber': instapayNumber,
      'orangeCashNumber': orangeCashNumber,
      'vodafoneCashNumber': vodafoneCashNumber,
    };
  }

  /// Convert to JSON for local storage (without Firestore Timestamp)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role.name,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'studentCode': studentCode,
      'deviceId': deviceId,
      'rememberDevice': rememberDevice,
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isActive': isActive,
      'instapayNumber': instapayNumber,
      'orangeCashNumber': orangeCashNumber,
      'vodafoneCashNumber': vodafoneCashNumber,
    };
  }

  /// Create from JSON (from local storage)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      role: _roleFromString(json['role'] as String),
      phoneNumber: json['phoneNumber'] as String?,
      profileImageUrl: json['profileImageUrl'] as String?,
      studentCode: json['studentCode'] as String?,
      deviceId: json['deviceId'] as String?,
      rememberDevice: json['rememberDevice'] as bool? ?? false,
      lastLoginAt: json['lastLoginAt'] != null 
          ? DateTime.parse(json['lastLoginAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isActive: json['isActive'] as bool? ?? true,
      instapayNumber: json['instapayNumber'] as String?,
      orangeCashNumber: json['orangeCashNumber'] as String?,
      vodafoneCashNumber: json['vodafoneCashNumber'] as String?,
    );
  }

  static UserRole _roleFromString(String role) {
    switch (role) {
      case 'admin':
        return UserRole.admin;
      case 'teacher':
        return UserRole.teacher;
      case 'student':
        return UserRole.student;
      default:
        return UserRole.student;
    }
  }

  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;
  bool get isAdmin => role == UserRole.admin;

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? phoneNumber,
    String? profileImageUrl,
    String? studentCode,
    String? deviceId,
    bool? rememberDevice,
    DateTime? lastLoginAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      studentCode: studentCode ?? this.studentCode,
      deviceId: deviceId ?? this.deviceId,
      rememberDevice: rememberDevice ?? this.rememberDevice,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      instapayNumber: instapayNumber ?? this.instapayNumber,
      orangeCashNumber: orangeCashNumber ?? this.orangeCashNumber,
      vodafoneCashNumber: vodafoneCashNumber ?? this.vodafoneCashNumber,
    );
  }

  @override
  List<Object?> get props => [
        id,
        email,
        name,
        role,
        phoneNumber,
        profileImageUrl,
        studentCode,
        deviceId,
        rememberDevice,
        lastLoginAt,
        createdAt,
        updatedAt,
        isActive,
        instapayNumber,
        orangeCashNumber,
        vodafoneCashNumber,
      ];
}
