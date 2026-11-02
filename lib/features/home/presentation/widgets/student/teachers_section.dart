import 'package:flutter/material.dart';
import '../../../../../core/utils/responsive_helper.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../../../../../config/theme/app_colors.dart';
import '../../../data/models/student_dashboard_model.dart';
import 'teacher_card_widget.dart';

class TeachersSection extends StatelessWidget {
  final List<TeacherCard> teachers;

  const TeachersSection({
    super.key,
    required this.teachers,
  });

  @override
  Widget build(BuildContext context) {
    if (teachers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.school_outlined,
                size: 64,
                color: AppColors.textDisabled,
              ),
              const SizedBox(height: 16),
              Text(
                'No teachers found',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'My Teachers',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
        const SizedBox(height: 16),
        AnimationLimiter(
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: teachers.length,
            itemBuilder: (context, index) {
              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 375),
                child: SlideAnimation(
                  verticalOffset: 50.0,
                  child: FadeInAnimation(
                    child: TeacherCardWidget(
                      teacher: teachers[index],
                      onTap: () {
                        // Navigate to teacher details
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

