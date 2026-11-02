import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/logger.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/data/models/teacher_profile_model.dart';
import '../../../auth/data/models/user_model.dart';

abstract class AdminRepository {
  Future<({List<TeacherProfileModel>? teachers, Failure? failure})> getAllTeachers();
  Future<({TeacherProfileModel? teacher, Failure? failure})> getTeacherById(String teacherId);
  Future<({Failure? failure})> updateTeacherStatus(String teacherId, bool isActive);
  Future<({Failure? failure})> updateTeacher({
    required String teacherId,
    required String name,
    required String email,
    required String phoneNumber,
    String? password,
    String? bio,
    String? address,
    String? city,
    String? photoUrl,
    List<String>? subjects,
    List<String>? grades,
    double? photoAlignmentY,
  });
  Future<({Failure? failure})> deleteTeacher(String teacherId);
  Future<({Failure? failure})> createTeacherWithDetails({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    String? bio,
    String? photoUrl,
    required List<String> subjects,
    required List<String> grades,
    required bool isActive,
    bool isFeatured,
    int? featuredOrder,
    required String createdByAdminId,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  });
}

class AdminRepositoryImpl implements AdminRepository {
  final FirebaseFirestore firestore;
  final AuthRemoteDataSource authDataSource;

  AdminRepositoryImpl({
    required this.firestore,
    required this.authDataSource,
  });

  @override
  Future<({List<TeacherProfileModel>? teachers, Failure? failure})> getAllTeachers() async {
    try {
      final snapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .orderBy('createdAt', descending: true)
          .get();

      final teachers = snapshot.docs
          .map((doc) => TeacherProfileModel.fromFirestore(doc))
          .toList();

      return (teachers: teachers, failure: null);
    } catch (e) {
      return (teachers: null, failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({TeacherProfileModel? teacher, Failure? failure})> getTeacherById(
    String teacherId,
  ) async {
    try {
      final doc = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(teacherId)
          .get();

      if (!doc.exists) {
        return (teacher: null, failure: const ServerFailure('Teacher not found'));
      }

      final teacher = TeacherProfileModel.fromFirestore(doc);
      return (teacher: teacher, failure: null);
    } catch (e) {
      return (teacher: null, failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({Failure? failure})> updateTeacherStatus(
    String teacherId,
    bool isActive,
  ) async {
    try {
      final batch = firestore.batch();

      // Update teacher profile
      batch.update(
        firestore.collection(FirebaseConstants.teachersCollection).doc(teacherId),
        {
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

      // Update user document
      batch.update(
        firestore.collection(FirebaseConstants.usersCollection).doc(teacherId),
        {
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

      await batch.commit();

      return (failure: null);
    } catch (e) {
      return (failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({Failure? failure})> updateTeacher({
    required String teacherId,
    required String name,
    required String email,
    required String phoneNumber,
    String? password,
    String? bio,
    String? address,
    String? city,
    String? photoUrl,
    List<String>? subjects,
    List<String>? grades,
    double? photoAlignmentY,
  }) async {
    try {
      // Prepare update data
      final updateData = <String, dynamic>{
        'name': name,
        'email': email.toLowerCase(),
        'phoneNumber': phoneNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (bio != null && bio.isNotEmpty) {
        updateData['bio'] = bio;
      }
      if (address != null && address.isNotEmpty) {
        updateData['address'] = address;
      }
      if (city != null && city.isNotEmpty) {
        updateData['city'] = city;
      }
      if (photoUrl != null && photoUrl.isNotEmpty) {
        // إضافة timestamp عشان نكسر الـ cache
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final urlWithTimestamp = photoUrl.contains('?') 
            ? '$photoUrl&t=$timestamp' 
            : '$photoUrl?t=$timestamp';
        updateData['profileImageUrl'] = urlWithTimestamp;
        updateData['photoUrl'] = urlWithTimestamp; // للتوافق مع الحقول القديمة
      }
      if (subjects != null && subjects.isNotEmpty) {
        updateData['subjects'] = subjects;
      }
      if (grades != null && grades.isNotEmpty) {
        updateData['grades'] = grades;
      }
      if (photoAlignmentY != null) {
        updateData['photoAlignmentY'] = photoAlignmentY;
      }

      final batch = firestore.batch();

      // Update teacher profile
      batch.update(
        firestore.collection(FirebaseConstants.teachersCollection).doc(teacherId),
        updateData,
      );

      // Update user document
      batch.update(
        firestore.collection(FirebaseConstants.usersCollection).doc(teacherId),
        {
          'name': name,
          'email': email.toLowerCase(),
          'phoneNumber': phoneNumber,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

      await batch.commit();

      // Update email and/or password in Firebase Auth if changed
      if (email.toLowerCase() != await _getOriginalEmail(teacherId) || password != null) {
        // Note: Changing email/password requires re-authentication
        // For admin panel, we'll need to use Firebase Admin SDK or Cloud Function
        // For now, we'll skip this and show a warning message
        AppLogger.warning('Email/Password update requires Admin SDK - skipping Firebase Auth update');
      }

      return (failure: null);
    } catch (e) {
      AppLogger.error('Failed to update teacher', e);
      return (failure: ServerFailure(e.toString()));
    }
  }

  Future<String> _getOriginalEmail(String teacherId) async {
    try {
      final doc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(teacherId)
          .get();
      return (doc.data()?['email'] as String?) ?? '';
    } catch (e) {
      return '';
    }
  }

  @override
  Future<({Failure? failure})> deleteTeacher(String teacherId) async {
    try {
      // Verify teacher is not admin
      final teacherDoc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(teacherId)
          .get();

      if (!teacherDoc.exists) {
        return (failure: const ServerFailure('Teacher not found'));
      }

      final user = UserModel.fromFirestore(teacherDoc);
      final isAdminUser = await authDataSource.isAdmin(user.email);

      if (user.role == UserRole.admin || isAdminUser) {
        return (failure: const ServerFailure('Cannot delete admin account'));
      }

      final batch = firestore.batch();

      // Delete teacher profile
      batch.delete(
        firestore.collection(FirebaseConstants.teachersCollection).doc(teacherId),
      );

      // Delete user document
      batch.delete(
        firestore.collection(FirebaseConstants.usersCollection).doc(teacherId),
      );

      await batch.commit();

      return (failure: null);
    } catch (e) {
      return (failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({Failure? failure})> createTeacherWithDetails({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    String? bio,
    String? photoUrl,
    required List<String> subjects,
    required List<String> grades,
    required bool isActive,
    bool isFeatured = false,
    int? featuredOrder,
    required String createdByAdminId,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  }) async {
    try {
      // First create Firebase Auth account with email/password
      final teacherUser = await authDataSource.createTeacherAccountByAdmin(
        email: email,
        name: name,
        phoneNumber: phoneNumber,
        password: password,
        createdByAdminId: createdByAdminId,
        instapayNumber: instapayNumber,
        orangeCashNumber: orangeCashNumber,
        vodafoneCashNumber: vodafoneCashNumber,
      );

      final teacherId = teacherUser.id;

      // Update teacher profile with additional details
      await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(teacherId)
          .set({
        'userId': teacherId,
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
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdByAdminId': createdByAdminId,
      }, SetOptions(merge: true));

      return (failure: null);
    } catch (e) {
      return (failure: ServerFailure(e.toString()));
    }
  }
}