import 'package:flutter/material.dart';

import '../../../config/theme/app_colors.dart';

// The student side reuses the shared pieces of the teacher design system so
// both halves of the app read as one product.
export '../teacher/teacher_ui.dart'
    show
        TeacherFormat,
        TeacherIconAction,
        TeacherSegmentedTabs,
        TeacherStagger,
        TeacherStatusPill,
        TeacherSurfaceCard,
        TeacherTabItem,
        TeacherTone,
        TeacherToneColor;

/// Design tokens for the student area: the same language as the teacher side
/// (thin orange rule, white cards with a hairline border, calm motion) on a
/// smaller type scale, so the student screens read light instead of heavy.
class StudentUi {
  StudentUi._();

  static const double radiusCard = 16;
  static const double radiusControl = 14;

  static const double gapXs = 6;
  static const double gapSm = 10;
  static const double gapMd = 14;
  static const double gapLg = 20;

  static BoxDecoration card({
    Color color = AppColors.surface,
    double radius = radiusCard,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border),
    );
  }

  static const TextStyle title = TextStyle(
    fontSize: 17.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    height: 1.3,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle name = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle meta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    height: 1.3,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textDisabled,
    height: 1.3,
  );
}

/// The top of a student page: the title with the thin orange rule beside it, a
/// quiet subtitle under it, and the page actions on the far side. Same shape as
/// the teacher header, one step smaller.
class StudentPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const StudentPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 20,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryDeep,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StudentUi.title,
                    ),
                  ),
                ],
              ),
              if (hasSubtitle) ...[
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 27),
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StudentUi.subtitle,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(width: 6),
          Row(mainAxisSize: MainAxisSize.min, children: actions),
        ],
      ],
    );
  }
}

/// Section label with the same thin orange rule, e.g. «المواد» or «المدرسون
/// المميزون», with an optional quiet action on the far side.
class StudentSectionHeader extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const StudentSectionHeader(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: AppColors.secondaryDeep,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StudentUi.sectionTitle,
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Small quiet chip used on the student cards (day, time, subject count).
class StudentChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const StudentChip({
    super.key,
    required this.icon,
    required this.label,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color.withValues(alpha: 0.9)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.95),
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One quiet action on a student card row: white with a hairline border and a
/// tinted icon, so the actions belong to the page instead of shouting.
class StudentActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const StudentActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 46,
          decoration: StudentUi.card(radius: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 15),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quiet info card: hairline border, a small orange rule beside the title.
class StudentInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const StudentInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: StudentUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 16,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.secondaryDeep,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 7),
              Icon(icon, color: AppColors.primary, size: 14),
              const SizedBox(width: 5),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
