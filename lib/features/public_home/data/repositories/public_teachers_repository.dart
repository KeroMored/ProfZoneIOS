import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/logger.dart';
import '../datasources/public_teachers_remote_datasource.dart';
import '../models/teacher_public_profile_model.dart';

abstract class PublicTeachersRepository {
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getAllActiveTeachers();
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getFeaturedTeachers();
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getTeachersBySubject(String subjectId);
  Future<({TeacherPublicProfileModel? teacher, Failure? failure})>
      getTeacherById(String teacherId);
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      searchTeachers(String query);
}

class PublicTeachersRepositoryImpl implements PublicTeachersRepository {
  final PublicTeachersRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  PublicTeachersRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  @override
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getAllActiveTeachers() async {
    try {
      AppLogger.debug('Fetching all active teachers from Firebase...');
      
      final teachers = await remoteDataSource.getAllActiveTeachers()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              AppLogger.warning('getAllActiveTeachers timed out');
              throw Exception('طلب البيانات استغرق وقتاً طويلاً');
            },
          );
      
      AppLogger.info('Successfully fetched ${teachers.length} teachers');
      return (teachers: teachers, failure: null);
      
    } on FirebaseException catch (e) {
      // Handle specific Firebase errors
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for teachers - returning empty', e);
        return (teachers: <TeacherPublicProfileModel>[], failure: null);
      }
      
      if (e.code == 'unavailable') {
        AppLogger.error('Firebase unavailable (network issue)', e);
        return (teachers: null, failure: NetworkFailure('لا يوجد اتصال بالإنترنت'));
      }
      
      AppLogger.error('Firebase error getting teachers', e);
      return (teachers: null, failure: ServerFailure(e.message ?? 'خطأ في الخادم'));
      
    } catch (e) {
      AppLogger.error('Error getting teachers', e);
      
      // Check if it's a network-related error
      if (e.toString().contains('network') || 
          e.toString().contains('connection') ||
          e.toString().contains('timeout')) {
        return (teachers: null, failure: NetworkFailure('تحقق من اتصالك بالإنترنت'));
      }
      
      return (teachers: null, failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getFeaturedTeachers() async {
    // Don't fail the whole UI if featured teachers fail
    try {
      final teachers = await remoteDataSource.getFeaturedTeachers();
      return (teachers: teachers, failure: null);
    } catch (e) {
      AppLogger.warning('Failed to get featured teachers (non-critical)', e);
      return (teachers: <TeacherPublicProfileModel>[], failure: null);
    }
  }

  @override
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      getTeachersBySubject(String subjectId) async {
    try {
      final teachers = await remoteDataSource.getTeachersBySubject(subjectId);
      return (teachers: teachers, failure: null);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for subject teachers', e);
        return (teachers: <TeacherPublicProfileModel>[], failure: null);
      }
      return (teachers: null, failure: ServerFailure(e.message ?? 'Server error'));
    } catch (e) {
      return (teachers: null, failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({TeacherPublicProfileModel? teacher, Failure? failure})>
      getTeacherById(String teacherId) async {
    try {
      final teacher = await remoteDataSource.getTeacherById(teacherId);
      return (teacher: teacher, failure: null);
    } catch (e) {
      return (teacher: null, failure: ServerFailure(e.toString()));
    }
  }

  @override
  Future<({List<TeacherPublicProfileModel>? teachers, Failure? failure})>
      searchTeachers(String query) async {
    try {
      final teachers = await remoteDataSource.searchTeachers(query);
      return (teachers: teachers, failure: null);
    } catch (e) {
      return (teachers: null, failure: ServerFailure(e.toString()));
    }
  }
}
