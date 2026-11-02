import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';

class ReportsDashboardScreen extends StatelessWidget {
  final String teacherId;
  final String teacherName;

  const ReportsDashboardScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => context.pushNamed('reportsHistory', extra: teacherId),
            tooltip: 'Report History',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(context),
            const SizedBox(height: 24),
            Text(
              'Generate Reports',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildReportCard(
              context,
              icon: Icons.people_alt,
              title: 'Attendance Report',
              description: 'View attendance statistics and trends',
              color: Colors.blue,
              onTap: () => context.pushNamed(
                'attendanceReport',
                extra: {'teacherId': teacherId, 'teacherName': teacherName},
              ),
            ),
            _buildReportCard(
              context,
              icon: Icons.book,
              title: 'Homework Report',
              description: 'Track homework completion and scores',
              color: Colors.green,
              onTap: () => context.pushNamed(
                'homeworkReport',
                extra: {'teacherId': teacherId, 'teacherName': teacherName},
              ),
            ),
            _buildReportCard(
              context,
              icon: Icons.payment,
              title: 'Payment Report',
              description: 'Financial overview and payment status',
              color: Colors.purple,
              onTap: () => context.pushNamed(
                'paymentReport',
                extra: {'teacherId': teacherId, 'teacherName': teacherName},
              ),
            ),
            _buildReportCard(
              context,
              icon: Icons.school,
              title: 'Students Report',
              description: 'Student performance and activity',
              color: Colors.orange,
              onTap: () => context.pushNamed(
                'studentsReport',
                extra: {'teacherId': teacherId, 'teacherName': teacherName},
              ),
            ),
            _buildReportCard(
              context,
              icon: Icons.groups,
              title: 'Groups Report',
              description: 'Group-wise analysis and comparison',
              color: Colors.teal,
              onTap: () => context.pushNamed(
                'groupsReport',
                extra: {'teacherId': teacherId, 'teacherName': teacherName},
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.analytics,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Analytics & Reports',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Generate comprehensive reports',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

