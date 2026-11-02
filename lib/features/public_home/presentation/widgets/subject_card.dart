import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_spacing.dart';
import '../../data/models/subject_model.dart';

class SubjectCard extends StatelessWidget {
  final SubjectModel subject;
  final int teacherCount;

  const SubjectCard({
    super.key,
    required this.subject,
    this.teacherCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push('/subject/${subject.id}');
      },
      child: Container(
        decoration: BoxDecoration(
          color: subject.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: subject.color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: subject.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                subject.icon,
                size: 32,
                color: subject.color,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subject.nameAr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: subject.color,
                  ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '$teacherCount مدرس',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: subject.color.withValues(alpha: 0.7),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

