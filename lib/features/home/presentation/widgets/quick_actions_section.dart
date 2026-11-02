import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';
import 'quick_action_button.dart';

class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = [
      {
        'label': 'Take Attendance',
        'icon': Icons.qr_code_scanner,
        'color': AppColors.primary,
        'route': '/attendance',
      },
      {
        'label': 'Add Student',
        'icon': Icons.person_add,
        'color': AppColors.secondary,
        'route': '/students/add',
      },
      {
        'label': 'Create Group',
        'icon': Icons.group_add,
        'color': AppColors.accent,
        'route': '/groups/add',
      },
      {
        'label': 'Add Homework',
        'icon': Icons.assignment_add,
        'color': AppColors.info,
        'route': '/homework/add',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final action = actions[index];
            return QuickActionButton(
              label: action['label'] as String,
              icon: action['icon'] as IconData,
              color: action['color'] as Color,
              onPressed: () {
                // Navigate to route when implemented
              },
            );
          },
        ),
      ],
    );
  }
}

