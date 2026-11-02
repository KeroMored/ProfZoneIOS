import 'package:flutter/material.dart';
import '../../../../../core/utils/responsive_helper.dart';

import '../../../../../config/theme/app_colors.dart';
import '../../../data/models/student_dashboard_model.dart';
import 'student_homework_item.dart';

class RecentHomeworkSection extends StatelessWidget {
  final List<StudentHomework> homework;

  const RecentHomeworkSection({
    super.key,
    required this.homework,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Homework',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
              ),
              if (homework.isNotEmpty)
                TextButton(
                  onPressed: () {},
                  child: const Text('View All'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (homework.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 48,
                    color: AppColors.textDisabled,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No homework assignments',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: homework.length > 5 ? 5 : homework.length,
            itemBuilder: (context, index) {
              return StudentHomeworkItem(homework: homework[index]);
            },
          ),
      ],
    );
  }
}

