import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/logger.dart';
import '../../data/models/dashboard_stats_model.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepository repository;

  DashboardCubit({required this.repository}) : super(DashboardInitial());

  Future<void> loadDashboard(String teacherId) async {
    emit(DashboardLoading());

    try {
      // Load all data in parallel
      final results = await Future.wait([
        repository.getTeacherStats(teacherId),
        repository.getRecentActivities(teacherId),
        repository.getUpcomingClasses(teacherId),
        repository.getAdvertisements(),
      ]);

      final statsResult = results[0] as ({
        DashboardStatsModel? stats,
        dynamic failure
      });
      final activitiesResult = results[1] as ({
        List<RecentActivity>? activities,
        dynamic failure
      });
      final classesResult = results[2] as ({
        List<UpcomingClass>? classes,
        dynamic failure
      });
      final adsResult = results[3] as ({List<Advertisement>? ads, dynamic failure});

      if (statsResult.failure != null) {
        emit(DashboardError(statsResult.failure.message));
        return;
      }

      emit(DashboardLoaded(
        stats: statsResult.stats!,
        activities: activitiesResult.activities ?? [],
        upcomingClasses: classesResult.classes ?? [],
        advertisements: adsResult.ads ?? [],
      ));
    } catch (e) {
      AppLogger.error('Failed to load dashboard', e);
      emit(DashboardError('Failed to load dashboard'));
    }
  }

  Future<void> refresh(String teacherId) async {
    await loadDashboard(teacherId);
  }
}
