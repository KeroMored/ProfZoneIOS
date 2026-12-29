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

/// The one student card used by the students page and by the group detail
/// screen, so a student looks the same everywhere.
class TeacherStudentCard extends StatelessWidget {
  final String name;
  final String? phone;
  final String? photoUrl;

  /// Optional small pill shown before the arrow, e.g. a count or a status.
  final String? badge;
  final IconData? badgeIcon;
  final TeacherTone badgeTone;

  /// Optional second line under the phone.
  final String? meta;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Replaces the arrow, e.g. a selection checkbox.
  final Widget? trailing;

  /// Dense variant used inside a group (a bit shorter).
  final bool dense;

  const TeacherStudentCard({
    super.key,
    required this.name,
    this.phone,
    this.photoUrl,
    this.badge,
    this.badgeIcon,
    this.badgeTone = TeacherTone.accent,
    this.meta,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatarSize = dense ? context.w(11.5) : context.w(12.5);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(TeacherUi.radiusCard),
        child: Ink(
          decoration: TeacherUi.card(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.w(3.6),
              vertical: dense ? context.h(1.3) : context.h(1.6),
            ),
            child: Row(
              children: [
                TeacherAvatar(
                  name: name,
                  photoUrl: photoUrl,
                  size: avatarSize,
                ),
                SizedBox(width: context.w(3)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeacherUi.name.copyWith(
                          fontSize: dense ? 14.5 : 15.5,
                        ),
                      ),
                      if (phone != null && phone!.isNotEmpty) ...[
                        SizedBox(height: context.h(0.45)),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_rounded,
                              size: 13,
                              color: AppColors.textDisabled,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                phone!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TeacherUi.meta.copyWith(
                                  fontSize: dense ? 12.5 : 13,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (meta != null && meta!.isNotEmpty) ...[
                        SizedBox(height: context.h(0.35)),
                        Text(
                          meta!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeacherUi.meta.copyWith(
                            fontSize: 12,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (badge != null) ...[
                  SizedBox(width: context.w(2)),
                  _Badge(
                    text: badge!,
                    icon: badgeIcon,
                    tone: badgeTone,
                  ),
                ],
                SizedBox(width: context.w(2)),
                trailing ??
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: AppColors.primary.withValues(alpha: 0.55),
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

class _Badge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final TeacherTone tone;

  const _Badge({required this.text, this.icon, required this.tone});

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            text,
            style: TextStyle(
              fontSize: 11.5,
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
