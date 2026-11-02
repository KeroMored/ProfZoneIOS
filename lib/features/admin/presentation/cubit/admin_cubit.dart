import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/utils/logger.dart';
import '../../../auth/data/repositories/auth_repository_impl.dart';
import '../../data/repositories/admin_repository.dart';
import 'admin_state.dart';

class AdminCubit extends Cubit<AdminState> {
  final AdminRepository adminRepository;
  final AuthRepository authRepository;

  AdminCubit({
    required this.adminRepository,
    required this.authRepository,
  }) : super(AdminInitial());

  Future<void> loadTeachers() async {
    emit(AdminLoading());

    final result = await adminRepository.getAllTeachers();

    if (result.failure != null) {
      emit(AdminError(result.failure!.message));
    } else if (result.teachers != null) {
      emit(AdminTeachersLoaded(result.teachers!));
    }
  }

  Future<void> createTeacher({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String adminId,
  }) async {
    emit(AdminLoading());

    try {
      final result = await authRepository.createTeacherAccountByAdmin(
        email: email,
        name: name,
        phoneNumber: phoneNumber,
        password: password,
        createdByAdminId: adminId,
      );

      if (result.failure != null) {
        emit(AdminError(result.failure!.message));
      } else {
        emit(AdminTeacherCreated());
        // Reload teachers list
        await loadTeachers();
      }
    } catch (e) {
      AppLogger.error('Failed to create teacher', e);
      // Get the actual error message
      String errorMessage = e.toString();
      emit(AdminError(errorMessage));
    }
  }

  Future<void> updateTeacherStatus(String teacherId, bool isActive) async {
    final result = await adminRepository.updateTeacherStatus(teacherId, isActive);

    if (result.failure != null) {
      emit(AdminError(result.failure!.message));
    } else {
      emit(AdminTeacherUpdated());
      // Reload teachers list
      await loadTeachers();
    }
  }

  Future<void> updateTeacher({
    required String teacherId,
    required String name,
    required String email,
    required String phoneNumber,
    String? password,
    String? bio,
    String? address,
    String? city,
    List<String>? subjects,
    List<String>? grades,
    File? imageFile,
    double? photoAlignmentY,
  }) async {
    emit(AdminLoading());

    try {
      // Upload image if provided
      String? photoUrl;
      if (imageFile != null) {
        photoUrl = await _uploadTeacherImage(imageFile, email);
      }

      final result = await adminRepository.updateTeacher(
        teacherId: teacherId,
        name: name,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        bio: bio,
        address: address,
        city: city,
        photoUrl: photoUrl,
        subjects: subjects,
        grades: grades,
        photoAlignmentY: photoAlignmentY,
      );

      if (result.failure != null) {
        emit(AdminError(result.failure!.message));
      } else {
        emit(AdminTeacherUpdated());
        // Reload teachers list
        await loadTeachers();
      }
    } catch (e) {
      AppLogger.error('Failed to update teacher', e);
      emit(AdminError(e.toString()));
    }
  }

  Future<void> deleteTeacher(String teacherId) async {
    final result = await adminRepository.deleteTeacher(teacherId);

    if (result.failure != null) {
      emit(AdminError(result.failure!.message));
    } else {
      emit(AdminTeacherDeleted());
      // Reload teachers list
      await loadTeachers();
    }
  }

  Future<void> createTeacherWithDetails({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    String? bio,
    required List<String> subjects,
    required List<String> grades,
    bool isFeatured = false,
    File? imageFile,
    required String createdByAdminId,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  }) async {
    emit(AdminLoading());

    try {
      // Upload image if provided
      String? photoUrl;
      if (imageFile != null) {
        photoUrl = await _uploadTeacherImage(imageFile, email);
      }

      // Create teacher with full details
      final result = await adminRepository.createTeacherWithDetails(
        email: email,
        name: name,
        phoneNumber: phoneNumber,
        password: password,
        bio: bio,
        photoUrl: photoUrl,
        subjects: subjects,
        grades: grades,
        isActive: true,
        isFeatured: isFeatured,
        featuredOrder: isFeatured ? await _getNextFeaturedOrder() : null,
        createdByAdminId: createdByAdminId,
        instapayNumber: instapayNumber,
        orangeCashNumber: orangeCashNumber,
        vodafoneCashNumber: vodafoneCashNumber,
      );

      if (result.failure != null) {
        emit(AdminError(result.failure!.message));
      } else {
        emit(AdminTeacherCreated());
        // Reload teachers list
        await loadTeachers();
      }
    } catch (e) {
      AppLogger.error('Failed to create teacher with details', e);
      emit(AdminError(e.toString()));
    }
  }

  Future<String> _uploadTeacherImage(File imageFile, String email) async {
    try {
      final fileName = '${email.replaceAll('@', '_').replaceAll('.', '_')}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance.ref().child('teachers/$fileName');
      
      await storageRef.putFile(imageFile);
      final downloadUrl = await storageRef.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      AppLogger.error('Failed to upload teacher image', e);
      rethrow;
    }
  }

  Future<int> _getNextFeaturedOrder() async {
    // For simplicity, just return a timestamp-based order
    return DateTime.now().millisecondsSinceEpoch ~/ 1000;
  }
}
