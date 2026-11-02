// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';
import '../buttons/animated_button.dart';

/// Premium error state widget with helpful actions and suggestions
class PremiumErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;
  final String? retryLabel;
  final IconData? icon;
  final List<ErrorAction>? actions;

  const PremiumErrorState({
    super.key,
    this.title = 'Oops! Something Went Wrong',
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Try Again',
    this.icon = Icons.error_outline_rounded,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.spacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated error icon
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    width: context.w(30),
                    height: context.w(30),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withOpacity(0.2),
                          blurRadius: context.w(6),
                          offset: Offset(0, context.h(1)),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: context.icon(16),
                      color: AppColors.error,
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: context.spacing.xl),

            // Title
            Text(
              title,
              style: TextStyle(
                fontSize: context.f(5.5),
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: context.spacing.md),

            // Error message
            Text(
              message,
              style: TextStyle(
                fontSize: context.f(4),
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: context.spacing.xxl),

            // Retry button
            AnimatedButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                onRetry();
              },
              label: retryLabel!,
              icon: Icons.refresh_rounded,
              backgroundColor: AppColors.error,
            ),

            // Additional actions
            if (actions != null && actions!.isNotEmpty) ...[
              SizedBox(height: context.spacing.md),
              ...actions!.map(
                (action) => Padding(
                  padding: EdgeInsets.only(top: context.spacing.sm),
                  child: TextButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      action.onPressed();
                    },
                    icon: Icon(action.icon, size: context.icon(4.5)),
                    label: Text(action.label, style: TextStyle(fontSize: context.f(4))),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Action item for error state
class ErrorAction {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const ErrorAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
}

/// Predefined error states for common scenarios
class ErrorStates {
  /// Network error
  static Widget networkError({required VoidCallback onRetry}) {
    return PremiumErrorState(
      title: 'No Internet Connection',
      message: 'Please check your connection and try again',
      onRetry: onRetry,
      icon: Icons.wifi_off_rounded,
    );
  }

  /// Server error
  static Widget serverError({required VoidCallback onRetry}) {
    return PremiumErrorState(
      title: 'Server Error',
      message: 'We\'re having trouble connecting to our servers. Please try again later.',
      onRetry: onRetry,
      icon: Icons.cloud_off_rounded,
    );
  }

  /// Not found error
  static Widget notFound({required VoidCallback onRetry}) {
    return PremiumErrorState(
      title: 'Not Found',
      message: 'The resource you\'re looking for doesn\'t exist or has been removed.',
      onRetry: onRetry,
      retryLabel: 'Go Back',
      icon: Icons.search_off_rounded,
    );
  }

  /// Permission denied
  static Widget permissionDenied({required VoidCallback onRetry}) {
    return PremiumErrorState(
      title: 'Permission Denied',
      message: 'You don\'t have permission to access this resource.',
      onRetry: onRetry,
      retryLabel: 'Request Access',
      icon: Icons.lock_outline_rounded,
    );
  }

  /// Generic error with custom message
  static Widget generic({
    required String message,
    required VoidCallback onRetry,
    List<ErrorAction>? actions,
  }) {
    return PremiumErrorState(
      message: message,
      onRetry: onRetry,
      actions: actions,
    );
  }
}
