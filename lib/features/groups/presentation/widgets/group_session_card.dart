import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';

/// One lesson (session) row inside a group: the date as the primary line, the
/// attendance percentage as a status pill, the time and the attendance count as
/// chips. Same card language as the rest of the teacher area. There is no
/// cancelled state: a lesson is shown with its own data, and a lesson with no
/// attendance simply shows zero.
class GroupSessionCard extends StatelessWidget {
  final DateTime sessionDate;
  final int attendanceCount;
  final int totalStudents;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const GroupSessionCard({
    super.key,
    required this.sessionDate,
    required this.attendanceCount,
    this.totalStudents = 0,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final hasRate = totalStudents > 0;
    final attendanceRate = hasRate ? (attendanceCount / totalStudents * 100) : 0.0;

    final rateTone = attendanceRate >= 80
        ? TeacherTone.accent
        : attendanceRate >= 60
            ? TeacherTone.warm
            : TeacherTone.danger;

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: TeacherSurfaceCard(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    TeacherFormat.dayAndDate(sessionDate),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (hasRate) ...[
                  const SizedBox(width: 8),
                  TeacherStatusPill(
                    label: '${attendanceRate.toStringAsFixed(0)}%',
                    tone: rateTone,
                    icon: Icons.insights_rounded,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TeacherInfoChip(
                  icon: Icons.access_time_rounded,
                  label: TeacherFormat.time(sessionDate),
                  tone: TeacherTone.brand,
                ),
                const SizedBox(width: 8),
                TeacherInfoChip(
                  icon: Icons.people_alt_rounded,
                  label: totalStudents > 0
                      ? 'حضر $attendanceCount من $totalStudents'
                      : 'حضر ${TeacherFormat.students(attendanceCount)}',
                  tone: TeacherTone.neutral,
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: AppColors.textDisabled,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
