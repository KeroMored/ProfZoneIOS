import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ProfessionalShimmer;
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../../data/models/live_session_model.dart';

/// One live session on the teacher's Live list, in the same card language as
/// the rest of the teacher area: white card, hairline border, brand rail, the
/// status as a pill, the time and the viewers as chips.
class TeacherLiveCard extends StatelessWidget {
  final LiveSessionModel live;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onStart;
  final VoidCallback onJoin;
  final VoidCallback onEnd;
  final VoidCallback onAttendance;

  const TeacherLiveCard({
    super.key,
    required this.live,
    required this.onTap,
    required this.onLongPress,
    required this.onStart,
    required this.onJoin,
    required this.onEnd,
    required this.onAttendance,
  });

  static String statusText(LiveStatus status) {
    switch (status) {
      case LiveStatus.scheduled:
        return 'مجدول';
      case LiveStatus.live:
        return 'مباشر';
      case LiveStatus.ended:
        return 'انتهى';
    }
  }

  static TeacherTone statusTone(LiveStatus status) {
    switch (status) {
      case LiveStatus.scheduled:
        return TeacherTone.brand;
      case LiveStatus.live:
        return TeacherTone.danger;
      case LiveStatus.ended:
        return TeacherTone.neutral;
    }
  }

  static IconData statusIcon(LiveStatus status) {
    switch (status) {
      case LiveStatus.scheduled:
        return Icons.schedule_rounded;
      case LiveStatus.live:
        return Icons.sensors_rounded;
      case LiveStatus.ended:
        return Icons.check_circle_outline_rounded;
    }
  }

  /// Arabic relative time with proper Arabic counting, so the card never shows
  /// "منذ 1 يوم" or the package's English "a day ago".
  static String _arabicCount(int value, String one, String two, String few, String many) {
    if (value == 1) return one;
    if (value == 2) return two;
    if (value >= 3 && value <= 10) return '$value $few';
    return '$value $many';
  }

  static String relativeAr(DateTime time) {
    final difference = DateTime.now().difference(time);
    final isFuture = difference.isNegative;
    final gap = difference.abs();

    String amount;
    if (gap.inMinutes < 1) {
      return 'الآن';
    } else if (gap.inMinutes < 60) {
      amount = _arabicCount(gap.inMinutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة');
    } else if (gap.inHours < 24) {
      amount = _arabicCount(gap.inHours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة');
    } else if (gap.inDays < 30) {
      amount = _arabicCount(gap.inDays, 'يوم', 'يومين', 'أيام', 'يوم');
    } else {
      amount = _arabicCount((gap.inDays / 30).floor(), 'شهر', 'شهرين', 'أشهر', 'شهر');
    }

    return isFuture ? 'بعد $amount' : 'منذ $amount';
  }

  static String timeText(LiveSessionModel live) {
    if (live.status == LiveStatus.live && live.startedAt != null) {
      return 'بدأ ${relativeAr(live.startedAt!)}';
    } else if (live.status == LiveStatus.ended && live.endedAt != null) {
      return 'انتهى ${relativeAr(live.endedAt!)}';
    } else if (live.scheduledAt != null) {
      return 'مجدول ${relativeAr(live.scheduledAt!)}';
    }
    return 'تم الإنشاء ${relativeAr(live.createdAt)}';
  }

  @override
  Widget build(BuildContext context) {
    final description = live.description?.trim() ?? '';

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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    live.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TeacherStatusPill(
                  label: statusText(live.status),
                  tone: statusTone(live.status),
                  icon: statusIcon(live.status),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: TeacherInfoChip(
                    icon: Icons.schedule_rounded,
                    label: timeText(live),
                    tone: TeacherTone.brand,
                  ),
                ),
                if (live.status == LiveStatus.live) ...[
                  const SizedBox(width: 8),
                  TeacherInfoChip(
                    icon: Icons.people_alt_rounded,
                    label: '${live.viewerCount} مشاهد',
                    tone: TeacherTone.accent,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (live.status == LiveStatus.scheduled)
                  Expanded(
                    child: TeacherButton(
                      label: 'بدء Live',
                      icon: Icons.play_arrow_rounded,
                      radius: 10,
                      onPressed: onStart,
                    ),
                  ),
                if (live.status == LiveStatus.live) ...[
                  Expanded(
                    child: TeacherButton(
                      label: 'الانضمام',
                      icon: Icons.videocam_rounded,
                      style: TeacherButtonStyle.tonal,
                      radius: 10,
                      onPressed: onJoin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TeacherButton(
                      label: 'إنهاء',
                      icon: Icons.stop_rounded,
                      style: TeacherButtonStyle.danger,
                      radius: 10,
                      onPressed: onEnd,
                    ),
                  ),
                ],
                if (live.status == LiveStatus.ended)
                  Expanded(
                    child: TeacherButton(
                      label: 'الحضور',
                      icon: Icons.people_alt_rounded,
                      style: TeacherButtonStyle.tonal,
                      radius: 10,
                      onPressed: onAttendance,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder with the same shape as [TeacherLiveCard].
class LiveCardSkeleton extends StatelessWidget {
  const LiveCardSkeleton({super.key});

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
            bar(0.55, 14),
            const SizedBox(height: 9),
            bar(0.32, 10),
            const SizedBox(height: 13),
            bar(0.42, 22),
          ],
        ),
      ),
    );
  }
}
