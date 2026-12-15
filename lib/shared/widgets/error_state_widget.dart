import 'package:flutter/material.dart';
import '../../core/utils/responsive_helper.dart';
import '../../config/theme/app_colors.dart';

class ErrorStateWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String? retryLabel;

  const ErrorStateWidget({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: context.icon(20),
              color: AppColors.error,
            ),
            SizedBox(height: context.spacing.xl),
            Text(
              'Oops! Something went wrong',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: context.f(5),
                  ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.spacing.md),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: context.f(3.5),
                  ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.spacing.xl),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(retryLabel ?? 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
