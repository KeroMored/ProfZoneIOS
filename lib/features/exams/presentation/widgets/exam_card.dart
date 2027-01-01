import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../data/models/exam_model.dart';

/// Exam row on the exams list: the shared surface card with its thin brand
/// rail, brand-only chips and a quiet status pill.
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TeacherSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam.title,
                        style: TeacherUi.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _buildStatusPill(),
                          if (exam.hasSchedule) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: TeacherInfoChip(
                                icon: Icons.schedule_rounded,
                                label: _getScheduleText(),
                                tone: TeacherTone.warm,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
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
                            Icon(Icons.publish_rounded, size: 19),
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
                            Icon(Icons.archive_rounded, size: 19),
                            SizedBox(width: 12),
                            Text('أرشفة'),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 19, color: AppColors.error),
                          SizedBox(width: 12),
                          Text('حذف',
                              style: TextStyle(color: AppColors.error)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                TeacherInfoChip(
                  icon: Icons.help_outline_rounded,
                  label: '${exam.totalQuestions} سؤال',
                ),
                TeacherInfoChip(
                  icon: Icons.groups_rounded,
                  label: '${exam.targetGroupIds.length} مجموعة',
                  tone: TeacherTone.accent,
                ),
                if (exam.status == ExamStatus.published &&
                    exam.totalSubmissions > 0) ...[
                  TeacherInfoChip(
                    icon: Icons.people_rounded,
                    label: '${exam.totalSubmissions} مشارك',
                    tone: TeacherTone.neutral,
                  ),
                  TeacherInfoChip(
                    icon: Icons.star_rounded,
                    label: '${exam.averageScore.toStringAsFixed(1)}%',
                    tone: TeacherTone.warm,
                  ),
                ],
              ],
            ),
            if (exam.targetGroupNames.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                exam.targetGroupNames.take(2).join(' • ') +
                    (exam.targetGroupNames.length > 2
                        ? '  +${exam.targetGroupNames.length - 2}'
                        : ''),
                style: TeacherUi.optionSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill() {
    switch (exam.status) {
      case ExamStatus.draft:
        return const TeacherStatusPill(
          label: 'مسودة',
          tone: TeacherTone.neutral,
          icon: Icons.drafts_rounded,
        );
      case ExamStatus.archived:
        return const TeacherStatusPill(
          label: 'مؤرشف',
          tone: TeacherTone.neutral,
          icon: Icons.archive_rounded,
        );
      case ExamStatus.published:
        if (exam.isAvailableNow) {
          return const TeacherStatusPill(
            label: 'متاح الآن',
            tone: TeacherTone.accent,
            icon: Icons.check_circle_rounded,
          );
        }
        return TeacherStatusPill(
          label: exam.statusMessage,
          tone: TeacherTone.brand,
          icon: Icons.schedule_rounded,
        );
    }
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
