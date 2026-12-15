// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';
import '../buttons/animated_button.dart';

/// Premium dialog with animations and custom styling
class PremiumDialog extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Widget? content;
  final String? primaryButtonLabel;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryButtonLabel;
  final VoidCallback? onSecondaryPressed;
  final IconData? icon;
  final Color? iconColor;
  final bool isDismissible;

  const PremiumDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.content,
    this.primaryButtonLabel,
    this.onPrimaryPressed,
    this.secondaryButtonLabel,
    this.onSecondaryPressed,
    this.icon,
    this.iconColor,
    this.isDismissible = true,
  });

  @override
  State<PremiumDialog> createState() => _PremiumDialogState();
}

class _PremiumDialogState extends State<PremiumDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => widget.isDismissible,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.w(6)),
            ),
            child: Container(
              constraints: BoxConstraints(maxWidth: context.w(100)),
              padding: EdgeInsets.all(context.spacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  if (widget.icon != null) ...[
                    Container(
                      width: context.w(16),
                      height: context.w(16),
                      decoration: BoxDecoration(
                        color: (widget.iconColor ?? AppColors.primary)
                            .withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.icon,
                        size: context.icon(8),
                        color: widget.iconColor ?? AppColors.primary,
                      ),
                    ),
                    SizedBox(height: context.spacing.lg),
                  ],

                  // Title
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: context.f(5),
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  // Subtitle
                  if (widget.subtitle != null) ...[
                    SizedBox(height: context.spacing.sm),
                    Text(
                      widget.subtitle!,
                      style: TextStyle(
                        fontSize: context.f(3.5),
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  // Content
                  if (widget.content != null) ...[
                    SizedBox(height: context.spacing.lg),
                    widget.content!,
                  ],

                  // Buttons
                  if (widget.primaryButtonLabel != null ||
                      widget.secondaryButtonLabel != null) ...[
                    SizedBox(height: context.spacing.xl),
                    Row(
                      children: [
                        if (widget.secondaryButtonLabel != null) ...[
                          Expanded(
                            child: TextButton(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                if (widget.onSecondaryPressed != null) {
                                  widget.onSecondaryPressed!();
                                } else {
                                  Navigator.pop(context);
                                }
                              },
                              child: Text(widget.secondaryButtonLabel!),
                            ),
                          ),
                          SizedBox(width: context.spacing.sm),
                        ],
                        if (widget.primaryButtonLabel != null)
                          Expanded(
                            child: AnimatedButton(
                              onPressed: widget.onPrimaryPressed ?? () {},
                              label: widget.primaryButtonLabel!,
                              isFullWidth: true,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Confirmation dialog
class ConfirmationDialog {
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    IconData? icon,
    Color? iconColor,
    bool isDanger = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => PremiumDialog(
        title: title,
        subtitle: message,
        icon: icon ?? (isDanger ? Icons.warning_rounded : Icons.info_rounded),
        iconColor: iconColor ?? (isDanger ? AppColors.error : AppColors.primary),
        primaryButtonLabel: confirmLabel,
        secondaryButtonLabel: cancelLabel,
        onPrimaryPressed: () {
          Navigator.pop(context, true);
        },
        onSecondaryPressed: () {
          Navigator.pop(context, false);
        },
      ),
    );
  }
}

/// Success dialog
class SuccessDialog {
  static Future<void> show({
    required BuildContext context,
    required String title,
    String? message,
    String buttonLabel = 'Done',
  }) {
    return showDialog(
      context: context,
      builder: (context) => PremiumDialog(
        title: title,
        subtitle: message,
        icon: Icons.check_circle_rounded,
        iconColor: AppColors.success,
        primaryButtonLabel: buttonLabel,
        onPrimaryPressed: () {
          Navigator.pop(context);
        },
      ),
    );
  }
}

/// Error dialog
class ErrorDialog {
  static Future<void> show({
    required BuildContext context,
    required String title,
    String? message,
    String buttonLabel = 'OK',
  }) {
    return showDialog(
      context: context,
      builder: (context) => PremiumDialog(
        title: title,
        subtitle: message,
        icon: Icons.error_rounded,
        iconColor: AppColors.error,
        primaryButtonLabel: buttonLabel,
        onPrimaryPressed: () {
          Navigator.pop(context);
        },
      ),
    );
  }
}

/// Loading dialog
class LoadingDialog {
  static void show(BuildContext context, {String? message}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: EdgeInsets.all(context.spacing.xl),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.w(4)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                if (message != null) ...[
                  SizedBox(height: context.spacing.md),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: context.f(3.5),
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void hide(BuildContext context) {
    Navigator.pop(context);
  }
}
