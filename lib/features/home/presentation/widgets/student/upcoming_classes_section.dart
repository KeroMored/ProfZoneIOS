import 'package:flutter/material.dart';
import '../../../../../core/utils/responsive_helper.dart';

import '../../../../../config/theme/app_colors.dart';
import '../../../data/models/student_dashboard_model.dart';
import 'student_upcoming_class_card.dart';

class UpcomingClassesSection extends StatelessWidget {
  final List<StudentUpcomingClass> classes;

  const UpcomingClassesSection({
    super.key,
    required this.classes,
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
                'Upcoming Classes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
              ),
              if (classes.isNotEmpty)
                TextButton(
                  onPressed: () {},
                  child: const Text('View All'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (classes.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.event_busy,
                    size: 48,
                    color: AppColors.textDisabled,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No upcoming classes',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16),
              itemCount: classes.length > 5 ? 5 : classes.length,
              itemBuilder: (context, index) {
                return StudentUpcomingClassCard(
                  upcomingClass: classes[index],
                );
              },
            ),
          ),
      ],
    );
  }
}

