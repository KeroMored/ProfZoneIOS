import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ProfessionalShimmer;
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../data/models/group_model.dart';

/// The card for one of today's sessions on the teacher home.
///
/// Hierarchy: group name first, then grade / subject, then the day and the
/// time. A session whose group is not active is shown muted with a status pill
/// instead of being hidden.
class TodaySessionCard extends StatelessWidget {
  final GroupModel group;
  final VoidCallback onTap;

  const TodaySessionCard({
    super.key,
    required this.group,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = group.name.trim();
    final cancelled = !group.isActive;

    // Only show grade / subject when they add something the name does not
    // already say, so the same text never appears twice.
    final metaParts = <String>[];
    for (final value in [group.grade.trim(), group.subject.trim()]) {
      if (value.isEmpty) continue;
      if (name.contains(value)) continue;
      if (metaParts.contains(value)) continue;
      metaParts.add(value);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: TeacherSurfaceCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: cancelled
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (cancelled) ...[
                  const SizedBox(width: 8),
                  const TeacherStatusPill(
                    label: 'ملغية',
                    icon: Icons.event_busy_rounded,
                  ),
                ],
              ],
            ),
            if (metaParts.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                metaParts.join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (group.dayOfWeek.trim().isNotEmpty)
                  TeacherInfoChip(
                    icon: Icons.calendar_today_rounded,
                    label: group.dayOfWeek.trim(),
                    tone: TeacherTone.brand,
                  ),
                if (group.dayOfWeek.trim().isNotEmpty &&
                    group.time.trim().isNotEmpty)
                  const SizedBox(width: 8),
                if (group.time.trim().isNotEmpty)
                  TeacherInfoChip(
                    icon: Icons.access_time_rounded,
                    label: group.time.trim(),
                    tone: TeacherTone.warm,
                  ),
                const Spacer(),
                Icon(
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

/// Loading placeholder with the same shape as [TodaySessionCard]. The card
/// stays white and only the text bars shimmer.
class TodaySessionCardSkeleton extends StatelessWidget {
  const TodaySessionCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double height) {
      return FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: widthFactor,
        child: ProfessionalShimmer(
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      );
    }

    Widget chip(double width) {
      return ProfessionalShimmer(
        child: Container(
          width: width,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(0.62, 14),
            const SizedBox(height: 9),
            bar(0.38, 10),
            const SizedBox(height: 13),
            Row(
              children: [
                chip(74),
                const SizedBox(width: 8),
                chip(64),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
