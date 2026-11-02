import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../../config/theme/app_colors.dart';
import '../../data/models/dashboard_stats_model.dart';

class ActivityListItem extends StatelessWidget {
  final RecentActivity activity;

  const ActivityListItem({
    super.key,
    required this.activity,
  });

  IconData _getIcon() {
    switch (activity.type) {
      case 'attendance':
        return Icons.check_circle;
      case 'payment':
        return Icons.payment;
      case 'homework':
        return Icons.assignment;
      case 'student':
        return Icons.person_add;
      case 'group':
        return Icons.group_add;
      default:
        return Icons.info;
    }
  }

  Color _getColor() {
    switch (activity.type) {
      case 'attendance':
        return AppColors.success;
      case 'payment':
        return AppColors.warning;
      case 'homework':
        return AppColors.info;
      case 'student':
        return AppColors.secondary;
      case 'group':
        return AppColors.accent;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: context.h(1.5)),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(context.w(3)),
        elevation: 1,
        shadowColor: AppColors.shadow,
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(
            horizontal: context.w(4),
            vertical: context.h(1),
          ),
          leading: Container(
            padding: EdgeInsets.all(context.w(2)),
            decoration: BoxDecoration(
              color: _getColor().withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(context.w(2)),
            ),
            child: Icon(
              _getIcon(),
              color: _getColor(),
              size: context.icon(6),
            ),
          ),
          title: Text(
            activity.title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontSize: context.f(3.5),
                ),
          ),
          subtitle: Text(
            activity.description,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: context.f(3),
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            timeago.format(activity.timestamp),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: context.f(2.75),
                ),
          ),
        ),
      ),
    );
  }
}
