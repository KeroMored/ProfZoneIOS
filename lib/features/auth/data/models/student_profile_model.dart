import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class StudentProfileModel extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String studentCode;
  final String? parentPhoneNumber;
  final String? grade;
  final String? school;
  final String? address;
  final String? city;
  final DateTime? birthDate;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Relations
  final List<String> teacherIds; // Many-to-many relation with teachers
  final List<String> groupIds; // Many-to-many relation with groups

  // Stats (pre-calculated from Firestore)
  final int totalTeachers;
  final int totalGroups;
  final double attendanceRate;
  final double homeworkCompletionRate;

  const StudentProfileModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.profileImageUrl,
    required this.studentCode,
    this.parentPhoneNumber,
    this.grade,
    this.school,
    this.address,
    this.city,
    this.birthDate,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.teacherIds = const [],
    this.groupIds = const [],
    this.totalTeachers = 0,
    this.totalGroups = 0,
    this.attendanceRate = 0.0,
    this.homeworkCompletionRate = 0.0,
  });

  factory StudentProfileModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final stats = data['stats'] as Map<String, dynamic>? ?? {};

    return StudentProfileModel(
      id: doc.id,
      userId: data['userId'] as String,
      name: data['name'] as String,
      email: data['email'] as String,
      phoneNumber: data['phoneNumber'] as String?,
      profileImageUrl: data['profileImageUrl'] as String?,
      studentCode: data['studentCode'] as String,
      parentPhoneNumber: data['parentPhoneNumber'] as String?,
      grade: data['grade'] as String?,
      school: data['school'] as String?,
      address: data['address'] as String?,
      city: data['city'] as String?,
      birthDate: data['birthDate'] != null
          ? (data['birthDate'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      teacherIds: List<String>.from(data['teacherIds'] ?? []),
      groupIds: List<String>.from(data['groupIds'] ?? []),
      totalTeachers: stats['totalTeachers'] as int? ?? 0,
      totalGroups: stats['totalGroups'] as int? ?? 0,
      attendanceRate: (stats['attendanceRate'] as num?)?.toDouble() ?? 0.0,
      homeworkCompletionRate:
          (stats['homeworkCompletionRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'studentCode': studentCode,
      'parentPhoneNumber': parentPhoneNumber,
      'grade': grade,
      'school': school,
      'address': address,
      'city': city,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'teacherIds': teacherIds,
      'groupIds': groupIds,
      'stats': {
        'totalTeachers': totalTeachers,
        'totalGroups': totalGroups,
        'attendanceRate': attendanceRate,
        'homeworkCompletionRate': homeworkCompletionRate,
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
        studentCode,
        parentPhoneNumber,
        grade,
        school,
        address,
        city,
        birthDate,
        isActive,
        createdAt,
        updatedAt,
        teacherIds,
        groupIds,
        totalTeachers,
        totalGroups,
        attendanceRate,
        homeworkCompletionRate,
      ];
}
