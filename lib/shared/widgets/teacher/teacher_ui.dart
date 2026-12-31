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
        return AppColors.secondaryDeep;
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
    // لما الصف مفيهوش لا مجموعة ولا صف دراسي، زرار الخيارات بيقف جنب
    // الاسم في نفس السطر بدل ما ينزل لوحده تحت.
    final inlineTrailing = trailing != null && !hasMeta;
    final showMetaRow = hasMeta || (!inlineTrailing && trailing == null);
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
              if (inlineTrailing) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          if (showMetaRow) ...[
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
                if (!inlineTrailing)
                  trailing ??
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: AppColors.textDisabled,
                      ),
              ],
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

/// The top of every teacher page: the page title with the thin orange rule
/// beside it, a quiet subtitle under it, and the page's icon actions on the far
/// side. It is the same shape as the title inside the login card, so every page
/// starts the same way.
class TeacherPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const TeacherPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  /// Height the header needs inside an [AppBar] (title + subtitle + breathing
  /// room). Use it for `toolbarHeight`.
  static const double height = 72;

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
                    width: 24,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryDeep,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
              if (hasSubtitle) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 32),
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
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

/// One icon action in a page header: a white rounded square with a hairline
/// border, so the actions read as part of the page instead of bare Material
/// icons. An optional [badge] puts a small orange count on the corner.
class TeacherIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String? badge;
  final bool busy;

  const TeacherIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.badge,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: busy ? null : onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (busy)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    )
                  else
                    Icon(icon, size: 19, color: AppColors.primary),
                  if (badge != null && !busy)
                    PositionedDirectional(
                      top: -5,
                      end: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(minWidth: 14),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryDeep,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                      ),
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

/// A calm entrance for list items: a short fade with a small rise, staggered a
/// little per row so a list settles instead of jumping. Replaces the older
/// alternating slide so lists feel quiet rather than animated.
class TeacherStagger extends StatefulWidget {
  final int index;
  final Widget child;

  const TeacherStagger({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<TeacherStagger> createState() => _TeacherStaggerState();
}

class _TeacherStaggerState extends State<TeacherStagger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 340),
    vsync: this,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  late final Animation<Offset> _rise = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    final delay = (widget.index.clamp(0, 8)) * 45;
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _rise, child: widget.child),
    );
  }
}

/// Arabic wording for the numbers the teacher pages show, so counts read
/// naturally instead of "1 طلاب".
class TeacherFormat {
  TeacherFormat._();

  static const List<String> _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String weekday(DateTime date) => _weekdays[date.weekday - 1];

  static String month(DateTime date) => _months[date.month - 1];

  /// «الخميس 31 ديسمبر» — with the year only when it is not this year.
  static String dayAndDate(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final base = '${weekday(date)} ${date.day} ${month(date)}';
    return date.year == today.year ? base : '$base ${date.year}';
  }

  /// «4:30 م» — 12-hour clock with the Arabic meridiem.
  static String time(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour < 12 ? 'ص' : 'م';
    return '$hour:$minute $suffix';
  }

  static String students(int n) {
    if (n == 1) return 'طالب واحد';
    if (n == 2) return 'طالبين';
    if (n >= 3 && n <= 10) return '$n طلاب';
    return '$n طالب';
  }

  static String groups(int n) {
    if (n == 1) return 'مجموعة واحدة';
    if (n == 2) return 'مجموعتين';
    if (n >= 3 && n <= 10) return '$n مجموعات';
    return '$n مجموعة';
  }

  static String sessions(int n) {
    if (n == 1) return 'حصة واحدة';
    if (n == 2) return 'حصتين';
    if (n >= 3 && n <= 10) return '$n حصص';
    return '$n حصة';
  }
}

/// One side of [TeacherSegmentedTabs].
class TeacherTabItem {
  final IconData icon;
  final String label;

  const TeacherTabItem({required this.icon, required this.label});
}

/// The switch used inside a group to move between its students and its
/// lessons: a quiet track with a white pill on the selected side, so it reads
/// as the same card language as everything else on the page.
class TeacherSegmentedTabs extends StatelessWidget {
  final TabController controller;
  final List<TeacherTabItem> tabs;

  const TeacherSegmentedTabs({
    super.key,
    required this.controller,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: controller,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
        indicator: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        tabs: [
          for (final tab in tabs)
            Tab(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(tab.icon, size: 17),
                  const SizedBox(width: 6),
                  Text(tab.label),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
