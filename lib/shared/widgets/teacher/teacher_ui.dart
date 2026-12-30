import 'package:flutter/material.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';

/// Design tokens for the teacher area.
///
/// Everything the teacher side shows (student cards, dialogs, buttons, option
/// rows) is built from these tokens so the whole area reads as one system
/// instead of a different design per screen. Colours come from the logo:
/// deep blue (primary), teal (accent) and orange (secondary).
class TeacherUi {
  TeacherUi._();

  // Radii
  static const double radiusCard = 20;
  static const double radiusControl = 16;
  static const double radiusDialog = 28;
  static const double radiusPill = 999;

  // Spacing (8pt grid)
  static const double gapXs = 6;
  static const double gapSm = 10;
  static const double gapMd = 16;
  static const double gapLg = 24;

  /// Soft elevation used by every card.
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  /// Slightly stronger elevation for dialogs and floating surfaces.
  static List<BoxShadow> get dialogShadow => [
        BoxShadow(
          color: AppColors.primaryDark.withValues(alpha: 0.18),
          blurRadius: 40,
          offset: const Offset(0, 18),
        ),
      ];

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [AppColors.primary, AppColors.primaryLight],
  );

  static LinearGradient tint(Color color) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          color.withValues(alpha: 0.16),
          color.withValues(alpha: 0.07),
        ],
      );

  static BoxDecoration card({
    Color color = AppColors.surface,
    double radius = radiusCard,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      boxShadow: cardShadow,
    );
  }

  // Text roles
  static TextStyle get name => const TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.25,
      );

  static TextStyle get meta => const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        height: 1.3,
      );

  static TextStyle get dialogTitle => const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.25,
      );

  static TextStyle get dialogSubtitle => const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle get optionTitle => const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.3,
      );

  static TextStyle get optionSubtitle => const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        height: 1.35,
      );
}

/// Colour roles for the option rows and buttons, so a screen never picks a
/// random Material colour. Each tone maps to a brand colour.
enum TeacherTone { brand, accent, warm, neutral, danger }

extension TeacherToneColor on TeacherTone {
  Color get color {
    switch (this) {
      case TeacherTone.brand:
        return AppColors.primary;
      case TeacherTone.accent:
        return AppColors.accent;
      case TeacherTone.warm:
        return AppColors.secondary;
      case TeacherTone.neutral:
        return AppColors.primaryLight;
      case TeacherTone.danger:
        return AppColors.error;
    }
  }
}

/// Avatar used on every student card: photo when there is one, otherwise the
/// first letter on the brand gradient.
class TeacherAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double size;
  final bool square;

  const TeacherAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 48,
    this.square = false,
  });

  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final radius = square ? BorderRadius.circular(16) : null;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: TeacherUi.brandGradient,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius ?? BorderRadius.circular(size / 2),
        child: (photoUrl != null && photoUrl!.isNotEmpty)
            ? Image.network(
                photoUrl!,
                fit: BoxFit.cover,
                width: size,
                height: size,
                errorBuilder: (_, __, ___) => _initials(),
              )
            : _initials(),
      ),
    );
  }

  Widget _initials() {
    return Center(
      child: Text(
        _initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

/// The one student card used everywhere in the students area: a thin brand
/// rail on the leading edge, the name as the primary line, the phone on the far
/// side of the name line, the group as an outlined pill with the grade beside
/// it, a centred chevron and a hairline border. No drop shadow.
class TeacherStudentCard extends StatelessWidget {
  final String name;
  final String? phone;

  /// Group name shown as an outlined pill. Leave empty when the row is already
  /// inside that group.
  final String? group;

  /// Grade / class shown as quiet text next to the group pill.
  final String? grade;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Replaces the chevron, e.g. a selection checkbox or a menu button.
  final Widget? trailing;

  /// Tighter row used inside a group.
  final bool dense;

  const TeacherStudentCard({
    super.key,
    required this.name,
    this.phone,
    this.group,
    this.grade,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasMeta = (group != null && group!.trim().isNotEmpty) ||
        (grade != null && grade!.trim().isNotEmpty);
    final radius = BorderRadius.circular(14);

    final content = Padding(
      padding: EdgeInsets.fromLTRB(
        context.w(3.6),
        dense ? context.h(0.95) : context.h(1.15),
        context.w(3),
        dense ? context.h(0.95) : context.h(1.05),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: dense ? 14.5 : 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
              if (phone != null && phone!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  phone!,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: dense ? 11.5 : 12,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.3,
                    height: 1.2,
                  ),
                ),
              ],
            ],
          ),
          if (hasMeta || trailing == null) ...[
            SizedBox(height: dense ? 5 : 7),
            Row(
              children: [
                if (group != null && group!.trim().isNotEmpty)
                  _GroupPill(text: group!.trim(), dense: dense),
                if (group != null &&
                    group!.trim().isNotEmpty &&
                    grade != null &&
                    grade!.trim().isNotEmpty)
                  const SizedBox(width: 8),
                if (grade != null && grade!.trim().isNotEmpty)
                  Flexible(
                    child: Text(
                      grade!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: dense ? 10.5 : 11,
                        color: AppColors.textDisabled,
                        height: 1.2,
                      ),
                    ),
                  ),
                const Spacer(),
                trailing ??
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColors.textDisabled,
                    ),
              ],
            ),
          ] else ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: trailing!,
              ),
            ),
          ],
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        child: ClipRRect(
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              children: [
                content,
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: 0,
                  width: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.55),
                          AppColors.primary.withValues(alpha: 0.12),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupPill extends StatelessWidget {
  final String text;
  final bool dense;

  const _GroupPill({required this.text, required this.dense});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 9,
        vertical: dense ? 2 : 3,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TeacherUi.radiusPill),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: dense ? 10 : 10.5,
          fontWeight: FontWeight.w600,
          color: AppColors.primary.withValues(alpha: 0.8),
          height: 1.2,
        ),
      ),
    );
  }
}

/// Small tinted chip with an icon, used for the day and the time on the
/// session and group cards.
class TeacherInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final TeacherTone tone;

  const TeacherInfoChip({
    super.key,
    required this.icon,
    required this.label,
    this.tone = TeacherTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color.withValues(alpha: 0.9)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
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

/// Small status pill, e.g. "ملغية" or "مؤرشفة".
class TeacherStatusPill extends StatelessWidget {
  final String label;
  final TeacherTone tone;
  final IconData? icon;

  const TeacherStatusPill({
    super.key,
    required this.label,
    this.tone = TeacherTone.danger,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(TeacherUi.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared frame for the session and group cards: hairline border, soft radius,
/// no drop shadow, and an optional thin brand rail on the leading edge.
class TeacherSurfaceCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool rail;
  final EdgeInsetsGeometry padding;

  const TeacherSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.rail = true,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 14, 12),
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        child: ClipRRect(
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              children: [
                Padding(padding: padding, child: child),
                if (rail)
                  PositionedDirectional(
                    top: 0,
                    bottom: 0,
                    start: 0,
                    width: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.55),
                            AppColors.primary.withValues(alpha: 0.12),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Section label above a group of cards, e.g. "أدواتك".
class TeacherSectionLabel extends StatelessWidget {
  final String text;

  const TeacherSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: 4, bottom: context.h(1)),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Wide one-per-row navigation card: tinted icon badge, title and subtitle,
/// chevron. Used on the teacher "المزيد" page.
class TeacherNavCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final TeacherTone tone;
  final VoidCallback? onTap;

  const TeacherNavCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.tone = TeacherTone.brand,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    final radius = BorderRadius.circular(14);

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(context.w(3.6), context.h(1.5), context.w(3.4), context.h(1.5)),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: TeacherUi.tint(color),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, size: 21, color: color),
                  ),
                  SizedBox(width: context.w(3.2)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: TeacherUi.optionTitle),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TeacherUi.optionSubtitle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: AppColors.textDisabled,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
