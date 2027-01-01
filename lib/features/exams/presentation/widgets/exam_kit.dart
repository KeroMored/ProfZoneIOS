import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';

/// The exams module built from the same pieces as the approved teacher profile
/// and student detail pages, so an exams screen reads as the same product.
class ExamKit {
  ExamKit._();

  /// Page bar: the shared header with its thin orange rule, plus the quiet
  /// rounded back action the rest of the app uses.
  static PreferredSizeWidget appBar(
    BuildContext context, {
    required String title,
    String? subtitle,
    List<Widget> actions = const [],
    VoidCallback? onBack,
    IconData leadingIcon = Icons.arrow_back_rounded,
    PreferredSizeWidget? bottom,
  }) {
    return AppBar(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: TeacherPageHeader.height,
      titleSpacing: 16,
      leadingWidth: 60,
      leading: Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16),
          child: TeacherIconAction(
            icon: leadingIcon,
            tooltip: 'رجوع',
            onPressed: onBack ?? () => Navigator.pop(context),
          ),
        ),
      ),
      title: TeacherPageHeader(
        title: title,
        subtitle: subtitle,
        actions: actions,
      ),
      bottom: bottom,
    );
  }

  /// Quiet text field: white fill, hairline border, the same radius and type
  /// scale as the cards around it.
  static InputDecoration input({
    String? label,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? helper,
  }) {
    const side = BorderSide(color: AppColors.border);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(StudentUi.radiusControl),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(AppColors.border, 1),
      enabledBorder: border(AppColors.border, 1),
      focusedBorder: border(AppColors.primary, 1.4),
      errorBorder: border(AppColors.error, 1),
      focusedErrorBorder: border(AppColors.error, 1.4),
      labelStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
      floatingLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
      hintStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: AppColors.textDisabled,
      ),
      helperStyle: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      ),
      errorStyle: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
      constraints: const BoxConstraints(),
    ).applyDefaults(const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      border: UnderlineInputBorder(borderSide: side),
    ));
  }
}

/// Section card: the same quiet white card, orange rule and icon as
/// [StudentInfoCard], with an optional action on the far side.
class ExamSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  const ExamSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    if (trailing == null) {
      return StudentInfoCard(
        icon: icon,
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: StudentUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentSectionHeader(title, trailing: trailing),
          const SizedBox(height: StudentUi.gapSm),
          ...children,
        ],
      ),
    );
  }
}

/// Selectable chip in the shared chip language: tinted at 7% when selected,
/// hairline when not.
class ExamChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const ExamChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.07)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quiet secondary button: tonal fill, same shape as [TeacherButton].
class ExamTonalButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  const ExamTonalButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TeacherButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
      style: TeacherButtonStyle.tonal,
      height: 44,
      labelSize: 13,
    );
  }
}
