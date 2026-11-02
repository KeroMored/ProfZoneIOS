import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../domain/services/bulk_sync_service.dart';

class SyncProgressDialog extends StatelessWidget {
  final int currentSession;
  final int totalSessions;
  final VoidCallback? onCancel;

  const SyncProgressDialog({
    Key? key,
    required this.currentSession,
    required this.totalSessions,
    this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final progress = totalSessions > 0 ? currentSession / totalSessions : 0.0;

    return PopScope(
      canPop: true, // Allow dismissing with back button
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.w(4)),
        ),
        child: Padding(
          padding: EdgeInsets.all(context.spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Close button (X)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(width: context.w(10)), // Spacer for centering
                  Icon(
                    Icons.cloud_sync,
                    size: context.icon(12),
                    color: Colors.blue,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
              SizedBox(height: context.spacing.xs),
              Text(
                'جاري المزامنة...',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: context.f(5),
                    ),
              ),
              SizedBox(height: context.spacing.xs),
              Text(
                '($currentSession من $totalSessions)',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                      fontSize: context.f(4),
                    ),
              ),
              SizedBox(height: context.spacing.xl),
              LinearProgressIndicator(
                value: progress,
                minHeight: context.h(1),
                borderRadius: BorderRadius.circular(context.w(1)),
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
              SizedBox(height: context.spacing.md),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: context.f(3.5),
                    ),
              ),
              SizedBox(height: context.spacing.md),
              Text(
                'يمكنك إغلاق النافذة، المزامنة ستستمر في الخلفية',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontSize: context.f(3),
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void show(
    BuildContext context, {
    required int currentSession,
    required int totalSessions,
    VoidCallback? onCancel,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SyncProgressDialog(
        currentSession: currentSession,
        totalSessions: totalSessions,
        onCancel: onCancel,
      ),
    );
  }

  static void showResult(
    BuildContext context,
    SyncResult result,
  ) {
    String title;
    String message;
    IconData icon;
    Color color;

    if (result.isComplete) {
      title = 'تمت المزامنة بنجاح';
      message = 'تم مزامنة جميع الحصص بنجاح';
      icon = Icons.check_circle;
      color = Colors.green;
    } else if (result.isPartial) {
      title = 'مزامنة جزئية';
      message =
          'تم مزامنة ${result.successCount} من ${result.totalSessions} حصص. فشل مزامنة ${result.failedCount} حصص';
      icon = Icons.warning;
      color = Colors.orange;
    } else {
      title = 'فشلت المزامنة';
      message = 'فشلت مزامنة بعض الحصص. يرجى المحاولة مرة أخرى';
      icon = Icons.error;
      color = Colors.red;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: color, size: context.icon(6)),
            SizedBox(width: context.spacing.xs),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: context.f(4.5)),
              ),
            ),
          ],
        ),
        content: Text(message, style: TextStyle(fontSize: context.f(3.5))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('حسناً', style: TextStyle(fontSize: context.f(3.5))),
          ),
        ],
      ),
    );

    // Auto-dismiss after 2 seconds for complete success
    if (result.isComplete) {
      Future.delayed(const Duration(seconds: 2), () {
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      });
    }
  }
}

