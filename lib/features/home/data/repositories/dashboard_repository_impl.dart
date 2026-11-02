import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/dashboard_remote_datasource.dart';
import '../models/dashboard_stats_model.dart';

abstract class DashboardRepository {
  Future<({DashboardStatsModel? stats, Failure? failure})> getTeacherStats(
    String teacherId,
  );

  Future<({List<RecentActivity>? activities, Failure? failure})>
      getRecentActivities(String teacherId);

  Future<({List<UpcomingClass>? classes, Failure? failure})> getUpcomingClasses(
    String teacherId,
  );

  Future<({List<Advertisement>? ads, Failure? failure})> getAdvertisements();
}

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  DashboardRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  @override
  Future<({DashboardStatsModel? stats, Failure? failure})> getTeacherStats(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        stats: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final stats = await remoteDataSource.getTeacherStats(teacherId);
      return (stats: stats, failure: null);
    } on ServerException catch (e) {
      return (stats: null, failure: ServerFailure(e.message));
    } catch (e) {
      return (stats: null, failure: const ServerFailure('Failed to load stats'));
    }
  }

  @override
  Future<({List<RecentActivity>? activities, Failure? failure})>
      getRecentActivities(String teacherId) async {
    if (!await networkInfo.isConnected) {
      return (
        activities: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final activities = await remoteDataSource.getRecentActivities(teacherId);
      return (activities: activities, failure: null);
    } catch (e) {
      return (
        activities: <RecentActivity>[],
        failure: const ServerFailure('Failed to load activities')
      );
    }
  }

  @override
  Future<({List<UpcomingClass>? classes, Failure? failure})> getUpcomingClasses(
    String teacherId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        classes: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final classes = await remoteDataSource.getUpcomingClasses(teacherId);
      return (classes: classes, failure: null);
    } catch (e) {
      return (
        classes: <UpcomingClass>[],
        failure: const ServerFailure('Failed to load classes')
      );
    }
  }

  @override
  Future<({List<Advertisement>? ads, Failure? failure})>
      getAdvertisements() async {
    if (!await networkInfo.isConnected) {
      return (
        ads: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final ads = await remoteDataSource.getAdvertisements();
      return (ads: ads, failure: null);
    } catch (e) {
      return (ads: <Advertisement>[], failure: const ServerFailure('Failed to load ads'));
    }
  }
}
