import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/dashboard_stats_model.dart';
import 'stat_card.dart';

class StatsOverviewSection extends StatelessWidget {
  final DashboardStatsModel stats;

  const StatsOverviewSection({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final statItems = [
      {
        'title': 'Total Students',
        'value': '${stats.totalStudents}',
        'icon': Icons.people,
        'color': AppColors.primary,
      },
      {
        'title': 'Groups',
        'value': '${stats.totalGroups}',
        'icon': Icons.groups,
        'color': AppColors.secondary,
      },
      {
        'title': 'Today Attendance',
        'value': '${stats.todayAttendance}',
        'icon': Icons.check_circle,
        'color': AppColors.success,
      },
      {
        'title': 'Pending Payments',
        'value': '${stats.pendingPayments}',
        'icon': Icons.payment,
        'color': AppColors.warning,
      },
      {
        'title': 'Pending Homework',
        'value': '${stats.pendingHomework}',
        'icon': Icons.assignment,
        'color': AppColors.info,
      },
      {
        'title': 'Total Sessions',
        'value': '${stats.totalSessions}',
        'icon': Icons.event,
        'color': AppColors.accent,
      },
      {
        'title': 'Monthly Revenue',
        'value': '${stats.monthlyRevenue.toStringAsFixed(0)} EGP',
        'icon': Icons.attach_money,
        'color': AppColors.success,
      },
      {
        'title': 'Attendance Rate',
        'value': '${stats.attendanceRate.toStringAsFixed(1)}%',
        'icon': Icons.trending_up,
        'color': AppColors.primary,
      },
    ];

    return AnimationLimiter(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.15,
        ),
        itemCount: statItems.length,
        itemBuilder: (context, index) {
          final item = statItems[index];
          return AnimationConfiguration.staggeredGrid(
            position: index,
            duration: const Duration(milliseconds: 375),
            columnCount: 2,
            child: ScaleAnimation(
              child: FadeInAnimation(
                child: StatCard(
                  title: item['title'] as String,
                  value: item['value'] as String,
                  icon: item['icon'] as IconData,
                  color: item['color'] as Color,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

