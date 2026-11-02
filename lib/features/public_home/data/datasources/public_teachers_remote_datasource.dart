import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/logger.dart';
import '../models/teacher_public_profile_model.dart';

abstract class PublicTeachersRemoteDataSource {
  Future<List<TeacherPublicProfileModel>> getAllActiveTeachers();
  Future<List<TeacherPublicProfileModel>> getFeaturedTeachers();
  Future<List<TeacherPublicProfileModel>> getTeachersBySubject(String subjectId);
  Future<TeacherPublicProfileModel?> getTeacherById(String teacherId);
  Future<List<TeacherPublicProfileModel>> searchTeachers(String query);
}

class PublicTeachersRemoteDataSourceImpl implements PublicTeachersRemoteDataSource {
  final FirebaseFirestore firestore;

  PublicTeachersRemoteDataSourceImpl({required this.firestore});

  @override
  Future<List<TeacherPublicProfileModel>> getAllActiveTeachers() async {
    try {
      AppLogger.debug('Starting Firestore query for active teachers...');
      
      // Try to get from cache first, then server
      final snapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .get();

      AppLogger.debug('Firestore query completed: ${snapshot.docs.length} teachers found');
      
      return snapshot.docs
          .map((doc) => TeacherPublicProfileModel.fromFirestore(doc))
          .toList();
          
    } on FirebaseException catch (e) {
      // Handle permission denied gracefully (return empty list)
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for teachers collection - returning empty list', e);
        return [];
      }
      
      // Handle network errors more gracefully
      if (e.code == 'unavailable') {
        AppLogger.error('Firebase unavailable - network issue', e);
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
          message: 'لا يوجد اتصال بالإنترنت',
        );
      }
      
      AppLogger.error('Firebase error getting active teachers: ${e.code}', e);
      throw Exception('Failed to load teachers: ${e.message}');
      
    } catch (e) {
      AppLogger.error('Failed to get active teachers', e);
      throw Exception('Failed to load teachers: $e');
    }
  }

  @override
  Future<List<TeacherPublicProfileModel>> getFeaturedTeachers() async {
    try {
      final snapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('isActive', isEqualTo: true)
          .where('isFeatured', isEqualTo: true)
          .get();

      // Sort by featuredOrder in memory
      final teachers = snapshot.docs
          .map((doc) => TeacherPublicProfileModel.fromFirestore(doc))
          .toList();
      
      teachers.sort((a, b) => (a.featuredOrder ?? 0).compareTo(b.featuredOrder ?? 0));
      
      return teachers;
    } on FirebaseException catch (e) {
      // Handle permission denied gracefully (return empty list)
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for featured teachers - returning empty list', e);
        return [];
      }
      AppLogger.error('Firebase error getting featured teachers', e);
      return [];
    } catch (e) {
      AppLogger.error('Failed to get featured teachers', e);
      // Return empty list instead of throwing to not break the UI
      return [];
    }
  }

  @override
  Future<List<TeacherPublicProfileModel>> getTeachersBySubject(String subjectId) async {
    try {
      final snapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('isActive', isEqualTo: true)
          .where('subjects', arrayContains: subjectId)
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => TeacherPublicProfileModel.fromFirestore(doc))
          .toList();
    } on FirebaseException catch (e) {
      // Handle permission denied gracefully
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for teachers by subject - returning empty list', e);
        return [];
      }
      AppLogger.error('Firebase error getting teachers by subject: $subjectId', e);
      throw Exception('Failed to load teachers: ${e.message}');
    } catch (e) {
      AppLogger.error('Failed to get teachers by subject: $subjectId', e);
      throw Exception('Failed to load teachers: $e');
    }
  }

  @override
  Future<TeacherPublicProfileModel?> getTeacherById(String teacherId) async {
    try {
      final doc = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(teacherId)
          .get();

      if (!doc.exists) return null;

      return TeacherPublicProfileModel.fromFirestore(doc);
    } catch (e) {
      AppLogger.error('Failed to get teacher: $teacherId', e);
      return null;
    }
  }

  @override
  Future<List<TeacherPublicProfileModel>> searchTeachers(String query) async {
    try {
      if (query.isEmpty) {
        return getAllActiveTeachers();
      }

      final snapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('isActive', isEqualTo: true)
          .get();

      final queryLower = query.toLowerCase();

      return snapshot.docs
          .map((doc) => TeacherPublicProfileModel.fromFirestore(doc))
          .where((teacher) =>
              teacher.name.toLowerCase().contains(queryLower) ||
              teacher.subjects.any((s) => s.toLowerCase().contains(queryLower)) ||
              teacher.grades.any((g) => g.toLowerCase().contains(queryLower)))
          .toList();
    } on FirebaseException catch (e) {
      // Handle permission denied gracefully
      if (e.code == 'permission-denied') {
        AppLogger.warning('Permission denied for search teachers - returning empty list', e);
        return [];
      }
      AppLogger.error('Firebase error searching teachers: $query', e);
      throw Exception('Search failed: ${e.message}');
    } catch (e) {
      AppLogger.error('Failed to search teachers: $query', e);
      throw Exception('Search failed: $e');
    }
  }
}
