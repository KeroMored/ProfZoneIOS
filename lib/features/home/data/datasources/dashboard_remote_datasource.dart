import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/utils/logger.dart';
import '../models/dashboard_stats_model.dart';

abstract class DashboardRemoteDataSource {
  Future<DashboardStatsModel> getTeacherStats(String teacherId);
  Future<List<RecentActivity>> getRecentActivities(String teacherId, {int limit = 10});
  Future<List<UpcomingClass>> getUpcomingClasses(String teacherId);
  Future<List<Advertisement>> getAdvertisements({int limit = 5});
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final FirebaseFirestore firestore;

  DashboardRemoteDataSourceImpl({required this.firestore});

  @override
  Future<DashboardStatsModel> getTeacherStats(String teacherId) async {
    try {
      final teacherDoc = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(teacherId)
          .get();

      if (!teacherDoc.exists) {
        AppLogger.warning('Teacher document not found for ID: $teacherId, returning empty stats');
        // Return empty stats instead of throwing error
        return DashboardStatsModel.fromFirestore({});
      }

      final stats = teacherDoc.data()?['stats'] as Map<String, dynamic>?;
      return DashboardStatsModel.fromFirestore(stats ?? {});
    } catch (e) {
      AppLogger.error('Failed to fetch teacher stats', e);
      // Return empty stats instead of throwing
      return DashboardStatsModel.fromFirestore({});
    }
  }

  @override
  Future<List<RecentActivity>> getRecentActivities(
    String teacherId, {
    int limit = 10,
  }) async {
    try {
      final snapshot = await firestore
          .collection(FirebaseConstants.activityLogsCollection)
          .where('teacherId', isEqualTo: teacherId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => RecentActivity.fromFirestore({
                ...doc.data(),
                'id': doc.id,
              }))
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch recent activities', e);
      return [];
    }
  }

  @override
  Future<List<UpcomingClass>> getUpcomingClasses(String teacherId) async {
    try {
      final now = DateTime.now();
      final snapshot = await firestore
          .collection(FirebaseConstants.attendanceSessionsCollection)
          .where('teacherId', isEqualTo: teacherId)
          .where('startTime', isGreaterThan: now.toIso8601String())
          .orderBy('startTime')
          .limit(5)
          .get();

      return snapshot.docs
          .map((doc) => UpcomingClass.fromFirestore({
                ...doc.data(),
                'id': doc.id,
              }))
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch upcoming classes', e);
      return [];
    }
  }

  @override
  Future<List<Advertisement>> getAdvertisements({int limit = 5}) async {
    try {
      final snapshot = await firestore
          .collection(FirebaseConstants.advertisementsCollection)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => Advertisement.fromFirestore({
                ...doc.data(),
                'id': doc.id,
              }))
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch advertisements', e);
      return [];
    }
  }
}
