import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class TeacherProfileModel extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String? bio;
  final String? specialization;
  final String? address;
  final String? city;
  final bool isActive;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Photo alignment for banner display (vertical position -1.0 to 1.0)
  final double? photoAlignmentY;

  // Stats (pre-calculated from Firestore)
  final int totalStudents;
  final int totalGroups;
  final int totalSessions;
  final double totalRevenue;

  const TeacherProfileModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.profileImageUrl,
    this.bio,
    this.specialization,
    this.address,
    this.city,
    this.isActive = true,
    this.isVerified = false,
    required this.createdAt,
    required this.updatedAt,
    this.photoAlignmentY,
    this.totalStudents = 0,
    this.totalGroups = 0,
    this.totalSessions = 0,
    this.totalRevenue = 0.0,
  });

  factory TeacherProfileModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final stats = data['stats'] as Map<String, dynamic>? ?? {};

    return TeacherProfileModel(
      id: doc.id,
      userId: data['userId'] as String,
      name: data['name'] as String,
      email: data['email'] as String,
      phoneNumber: data['phoneNumber'] as String?,
      profileImageUrl: data['profileImageUrl'] as String?,
      bio: data['bio'] as String?,
      specialization: data['specialization'] as String?,
      address: data['address'] as String?,
      city: data['city'] as String?,
      isActive: data['isActive'] as bool? ?? true,
      isVerified: data['isVerified'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      photoAlignmentY: (data['photoAlignmentY'] as num?)?.toDouble(),
      totalStudents: stats['totalStudents'] as int? ?? 0,
      totalGroups: stats['totalGroups'] as int? ?? 0,
      totalSessions: stats['totalSessions'] as int? ?? 0,
      totalRevenue: (stats['totalRevenue'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'bio': bio,
      'specialization': specialization,
      'address': address,
      'city': city,
      'isActive': isActive,
      'isVerified': isVerified,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'photoAlignmentY': photoAlignmentY,
      'stats': {
        'totalStudents': totalStudents,
        'totalGroups': totalGroups,
        'totalSessions': totalSessions,
        'totalRevenue': totalRevenue,
      },
    };
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        email,
        phoneNumber,
        profileImageUrl,
        bio,
        specialization,
        address,
        city,
        isActive,
        isVerified,
        createdAt,
        updatedAt,
        photoAlignmentY,
        totalStudents,
        totalGroups,
        totalSessions,
        totalRevenue,
      ];
}
