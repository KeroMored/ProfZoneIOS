import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Public teacher profile for home page display
class TeacherPublicProfileModel extends Equatable {
  final String id;
  final String name;
  final String? email;
  final String? phoneNumber;
  final String? bio;
  final String? photoUrl;
  final List<String> subjects; // Subject IDs
  final List<String> grades; // e.g., ["الصف الأول الثانوي", "الصف الثاني الثانوي"]
  final bool isActive;
  final bool isFeatured; // For banner ads
  final int? featuredOrder;
  final double? photoAlignmentY; // Photo alignment for banner display (-1.0 to 1.0)

  const TeacherPublicProfileModel({
    required this.id,
    required this.name,
    this.email,
    this.phoneNumber,
    this.bio,
    this.photoUrl,
    required this.subjects,
    required this.grades,
    required this.isActive,
    this.isFeatured = false,
    this.featuredOrder,
    this.photoAlignmentY,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        phoneNumber,
        bio,
        photoUrl,
        subjects,
        grades,
        isActive,
        isFeatured,
        featuredOrder,
        photoAlignmentY,
      ];

  factory TeacherPublicProfileModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TeacherPublicProfileModel(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'],
      phoneNumber: data['phoneNumber'],
      bio: data['bio'],
      photoUrl: data['photoUrl'],
      subjects: List<String>.from(data['subjects'] ?? []),
      grades: List<String>.from(data['grades'] ?? []),
      isActive: data['isActive'] ?? true,
      isFeatured: data['isFeatured'] ?? false,
      featuredOrder: data['featuredOrder'],
      photoAlignmentY: (data['photoAlignmentY'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'bio': bio,
      'photoUrl': photoUrl,
      'subjects': subjects,
      'grades': grades,
      'isActive': isActive,
      'isFeatured': isFeatured,
      'featuredOrder': featuredOrder,
      'photoAlignmentY': photoAlignmentY,
    };
  }

  TeacherPublicProfileModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phoneNumber,
    String? bio,
    String? photoUrl,
    List<String>? subjects,
    List<String>? grades,
    bool? isActive,
    bool? isFeatured,
    int? featuredOrder,
    double? photoAlignmentY,
  }) {
    return TeacherPublicProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      subjects: subjects ?? this.subjects,
      grades: grades ?? this.grades,
      isActive: isActive ?? this.isActive,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredOrder: featuredOrder ?? this.featuredOrder,
      photoAlignmentY: photoAlignmentY ?? this.photoAlignmentY,
    );
  }
}
