import 'package:equatable/equatable.dart';

import '../../data/models/dashboard_stats_model.dart';

abstract class DashboardState extends Equatable {
  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final DashboardStatsModel stats;
  final List<RecentActivity> activities;
  final List<UpcomingClass> upcomingClasses;
  final List<Advertisement> advertisements;

  DashboardLoaded({
    required this.stats,
    required this.activities,
    required this.upcomingClasses,
    required this.advertisements,
  });

  @override
  List<Object?> get props => [stats, activities, upcomingClasses, advertisements];
}

class DashboardError extends DashboardState {
  final String message;

  DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
