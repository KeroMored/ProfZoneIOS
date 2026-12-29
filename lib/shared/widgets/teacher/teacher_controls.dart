import 'package:flutter/material.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';
import 'teacher_ui.dart';

/// Button styles for the teacher area. One shape (pill), one height, four
/// roles: primary, tonal, ghost and danger.
enum TeacherButtonStyle { primary, tonal, ghost, danger }

class TeacherButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final TeacherButtonStyle style;
  final bool expanded;
  final bool loading;

  const TeacherButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.style = TeacherButtonStyle.primary,
    this.expanded = true,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = context.h(6.2).clamp(46.0, 56.0);
    final enabled = onPressed != null && !loading;

    Color background;
    Color foreground;
    BorderSide border = BorderSide.none;

    switch (style) {
      case TeacherButtonStyle.primary:
        background = AppColors.primary;
        foreground = Colors.white;
        break;
      case TeacherButtonStyle.tonal:
        background = AppColors.primary.withValues(alpha: 0.08);
        foreground = AppColors.primary;
        break;
      case TeacherButtonStyle.ghost:
        background = Colors.transparent;
        foreground = AppColors.textSecondary;
        border = BorderSide(color: AppColors.border);
        break;
      case TeacherButtonStyle.danger:
        background = AppColors.error.withValues(alpha: 0.1);
        foreground = AppColors.error;
        break;
    }

    final content = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          );

    final button = Material(
      color: enabled ? background : background.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(TeacherUi.radiusPill),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(TeacherUi.radiusPill),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TeacherUi.radiusPill),
            border: border == BorderSide.none ? null : Border.fromBorderSide(border),
          ),
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// The shell every teacher dialog uses: icon badge, title, subtitle, close
/// button, body and a footer with the dialog actions.
class TeacherDialogShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final TeacherTone tone;
  final Widget child;

  /// Actions row at the bottom. Pass the buttons in reading order.
  final List<Widget> actions;

  final double maxWidth;

  const TeacherDialogShell({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.tone = TeacherTone.brand,
    this.actions = const [],
    this.maxWidth = 440,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: maxWidth,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(TeacherUi.radiusDialog),
          boxShadow: TeacherUi.dialogShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.w(5),
                context.h(2.4),
                context.w(3),
                context.h(1.2),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: TeacherUi.tint(color),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  SizedBox(width: context.w(3)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: TeacherUi.dialogTitle),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(subtitle!, style: TeacherUi.dialogSubtitle),
                        ],
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  context.w(5),
                  context.h(1),
                  context.w(5),
                  actions.isEmpty ? context.h(3) : context.h(1.5),
                ),
                child: child,
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.w(5),
                  context.h(0.5),
                  context.w(5),
                  context.h(2.6),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 1,
                      color: AppColors.divider,
                      margin: EdgeInsets.only(bottom: context.h(1.6)),
                    ),
                    Row(children: actions),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One choice inside a dialog (add student / pick from another group ...).
class TeacherOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final TeacherTone tone;
  final VoidCallback? onTap;

  const TeacherOptionTile({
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            gradient: TeacherUi.tint(color),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.16)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.w(3.4),
              vertical: context.h(1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                SizedBox(width: context.w(3)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: TeacherUi.optionTitle),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TeacherUi.optionSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: color.withValues(alpha: 0.55),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty / error state used across the teacher screens.
class TeacherEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final TeacherTone tone;
  final Widget? action;

  const TeacherEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = TeacherTone.brand,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.w(8)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: TeacherUi.tint(color),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: color.withValues(alpha: 0.8)),
            ),
            SizedBox(height: context.h(2)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Search control for the teacher lists: one rounded field with a single
/// magnifier and a separate filter button that runs the search. No nested
/// container and no second magnifier.
class TeacherSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onSearch;
  final VoidCallback? onClear;
  final bool showClear;

  /// Optional extra square action after the filter button (e.g. QR scan).
  final Widget? extraAction;

  const TeacherSearchBar({
    super.key,
    required this.controller,
    required this.onSearch,
    this.hint = 'ابحث باسم الطالب أو رقم التليفون',
    this.onClear,
    this.showClear = false,
    this.extraAction,
  });

  @override
  Widget build(BuildContext context) {
    final height = context.h(6).clamp(46.0, 54.0);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: context.w(3.4)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => onSearch(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.hint,
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (showClear)
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(width: context.w(2)),
        _SquareAction(
          size: height,
          icon: Icons.tune_rounded,
          tooltip: 'بحث',
          onTap: onSearch,
        ),
        if (extraAction != null) ...[
          SizedBox(width: context.w(2)),
          extraAction!,
        ],
      ],
    );
  }
}

/// Square, tinted action used next to the search field.
class TeacherSquareAction extends StatelessWidget {
  final double size;
  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;

  const TeacherSquareAction({
    super.key,
    required this.size,
    required this.icon,
    this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) =>
      _SquareAction(size: size, icon: icon, tooltip: tooltip, onTap: onTap);
}

class _SquareAction extends StatelessWidget {
  final double size;
  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;

  const _SquareAction({
    required this.size,
    required this.icon,
    this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
