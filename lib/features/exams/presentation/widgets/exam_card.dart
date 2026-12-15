import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';

class ExamCard extends StatelessWidget {
  final ExamModel exam;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onPublish;
  final VoidCallback? onArchive;

  const ExamCard({
    super.key,
    required this.exam,
    required this.onTap,
    required this.onDelete,
    this.onPublish,
    this.onArchive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Icon + Title + Menu
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Gradient Icon
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withValues(alpha: 0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.quiz_rounded,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F1E33),
                                letterSpacing: 0,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            _buildStatusBadge(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          switch (value) {
                            case 'delete':
                              onDelete();
                              break;
                            case 'publish':
                              onPublish?.call();
                              break;
                            case 'archive':
                              onArchive?.call();
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          if (onPublish != null)
                            const PopupMenuItem(
                              value: 'publish',
                              child: Row(
                                children: [
                                  Icon(Icons.publish, size: 20),
                                  SizedBox(width: 12),
                                  Text('نشر'),
                                ],
                              ),
                            ),
                          if (onArchive != null)
                            const PopupMenuItem(
                              value: 'archive',
                              child: Row(
                                children: [
                                  Icon(Icons.archive, size: 20),
                                  SizedBox(width: 12),
                                  Text('أرشفة'),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, size: 20, color: Colors.red),
                                SizedBox(width: 12),
                                Text('حذف', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Info Chips Row
                  Row(
                    children: [
                      _buildInfoChip(
                        icon: Icons.help_outline_rounded,
                        label: '${exam.totalQuestions} سؤال',
                        color: const Color(0xFF3E6E9E),
                      ),
                      const SizedBox(width: 12),
                      _buildInfoChip(
                        icon: Icons.groups_rounded,
                        label: '${exam.targetGroupIds.length} مجموعة',
                        color: const Color(0xFF28808A),
                      ),
                    ],
                  ),

                  // Target Groups
                  if (exam.targetGroupNames.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: exam.targetGroupNames
                          .take(3)
                          .map((name) => _buildGroupChip(name))
                          .toList(),
                    ),
                    if (exam.targetGroupNames.length > 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '+ ${exam.targetGroupNames.length - 3} مجموعات أخرى',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                  ],

                  // Schedule Info
                  if (exam.hasSchedule) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF8A38).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFEF8A38).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: Color(0xFFEF8A38),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getScheduleText(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEF8A38),
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Statistics (if published)
                  if (exam.status == ExamStatus.published &&
                      exam.totalSubmissions > 0) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatChip(
                          icon: Icons.people_rounded,
                          label: '${exam.totalSubmissions} مشارك',
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        _buildStatChip(
                          icon: Icons.star_rounded,
                          label: '${exam.averageScore.toStringAsFixed(1)}%',
                          color: const Color(0xFFEF8A38),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    Color color;
    String text;
    IconData icon;

    switch (exam.status) {
      case ExamStatus.draft:
        color = Colors.grey;
        text = 'مسودة';
        icon = Icons.drafts_rounded;
        break;
      case ExamStatus.published:
        if (exam.isAvailableNow) {
          color = const Color(0xFF28808A);
          text = 'متاح الآن';
          icon = Icons.check_circle_rounded;
        } else {
          color = const Color(0xFF3E6E9E);
          text = exam.statusMessage;
          icon = Icons.schedule_rounded;
        }
        break;
      case ExamStatus.archived:
        color = Colors.grey;
        text = 'مؤرشف';
        icon = Icons.archive_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupChip(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        name,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
          letterSpacing: 0,
        ),
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  String _getScheduleText() {
    final dateFormat = DateFormat('dd/MM/yyyy', 'ar');
    final timeFormat = DateFormat('hh:mm a', 'ar');

    String text = '';

    if (exam.examDate != null) {
      text += dateFormat.format(exam.examDate!);
    }

    if (exam.startTime != null && exam.endTime != null) {
      if (text.isNotEmpty) text += ' • ';
      text +=
          '${timeFormat.format(exam.startTime!)} - ${timeFormat.format(exam.endTime!)}';
    }

    return text.isEmpty ? 'موعد محدد' : text;
  }
}

