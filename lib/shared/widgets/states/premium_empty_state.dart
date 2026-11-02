import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';
import '../buttons/animated_button.dart';

/// Premium empty state widget with Lottie animations and illustrations
class PremiumEmptyState extends StatelessWidget {
  final String? lottieAsset;
  final IconData? icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;
  final double? iconSize;

  const PremiumEmptyState({
    super.key,
    this.lottieAsset,
    this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.iconColor,
    this.iconSize,
  }) : assert(
          lottieAsset != null || icon != null,
          'Either lottieAsset or icon must be provided',
        );

  @override
  Widget build(BuildContext context) {
    final effectiveIconSize = iconSize ?? context.w(50);
    
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.spacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animation or Icon
            if (lottieAsset != null)
              Lottie.asset(
                lottieAsset!,
                width: effectiveIconSize,
                height: effectiveIconSize,
                repeat: true,
                fit: BoxFit.contain,
              )
            else if (icon != null)
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 600),
                tween: Tween(begin: 0.0, end: 1.0),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Container(
                      width: effectiveIconSize * 0.6,
                      height: effectiveIconSize * 0.6,
                      decoration: BoxDecoration(
                      color: (iconColor ?? AppColors.primary).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: effectiveIconSize * 0.4,
                        color: iconColor ?? AppColors.primary,
                      ),
                    ),
                  );
                },
              ),

            SizedBox(height: context.spacing.xl),

            // Title with fade-in animation
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, context.h(2.5) * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.f(5.5),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            SizedBox(height: context.spacing.md),

            // Subtitle with delayed fade-in
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1000),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, context.h(2.5) * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: context.f(4),
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // Action button
            if (onAction != null && actionLabel != null) ...[
              SizedBox(height: context.spacing.xxl),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 1200),
                tween: Tween(begin: 0.0, end: 1.0),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: child,
                  );
                },
                child: AnimatedButton(
                  onPressed: onAction!,
                  label: actionLabel!,
                  icon: Icons.add_rounded,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Predefined empty states for common scenarios
class EmptyStates {
  /// No students found
  static Widget noStudents({VoidCallback? onAction}) {
    return PremiumEmptyState(
      icon: Icons.school_outlined,
      title: 'No Students Yet',
      subtitle: 'Start building your class by adding your first student',
      actionLabel: 'Add Student',
      onAction: onAction,
      iconColor: AppColors.primary,
    );
  }

  /// No attendance records
  static Widget noAttendance({VoidCallback? onAction}) {
    return PremiumEmptyState(
      icon: Icons.event_available_outlined,
      title: 'No Attendance Records',
      subtitle: 'Create your first attendance session to track student presence',
      actionLabel: 'New Session',
      onAction: onAction,
      iconColor: AppColors.secondary,
    );
  }

  /// No payments
  static Widget noPayments({VoidCallback? onAction}) {
    return PremiumEmptyState(
      icon: Icons.payments_outlined,
      title: 'No Payment Records',
      subtitle: 'Payment history will appear here once students make payments',
      actionLabel: 'Record Payment',
      onAction: onAction,
      iconColor: AppColors.accent,
    );
  }

  /// No search results
  static Widget noSearchResults({required String query}) {
    return PremiumEmptyState(
      icon: Icons.search_off_outlined,
      title: 'No Results Found',
      subtitle: 'We couldn\'t find any results for "$query". Try a different search term.',
      iconColor: AppColors.textSecondary,
    );
  }

  /// No notifications
  static Widget noNotifications() {
    return PremiumEmptyState(
      icon: Icons.notifications_none_outlined,
      title: 'All Caught Up!',
      subtitle: 'You don\'t have any notifications at the moment',
      iconColor: AppColors.success,
    );
  }

  /// No classes
  static Widget noClasses({VoidCallback? onAction}) {
    return PremiumEmptyState(
      icon: Icons.class_outlined,
      title: 'No Classes Yet',
      subtitle: 'Create your first class to start managing students and attendance',
      actionLabel: 'Create Class',
      onAction: onAction,
      iconColor: AppColors.primary,
    );
  }

  /// Network error
  static Widget networkError({VoidCallback? onRetry}) {
    return PremiumEmptyState(
      icon: Icons.wifi_off_outlined,
      title: 'No Internet Connection',
      subtitle: 'Please check your connection and try again',
      actionLabel: 'Retry',
      onAction: onRetry,
      iconColor: AppColors.warning,
    );
  }
}
