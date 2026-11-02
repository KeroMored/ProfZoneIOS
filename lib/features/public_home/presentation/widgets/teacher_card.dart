import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../data/models/subject_model.dart';
import '../../data/models/teacher_public_profile_model.dart';

class TeacherCard extends StatelessWidget {
  final TeacherPublicProfileModel teacher;

  const TeacherCard({super.key, required this.teacher});

  @override
  Widget build(BuildContext context) {
    final nameSize = context.isMobile ? context.f(4) : context.f(3.5);
    final badgeSize = context.isMobile ? 11.0 : 9.5;
    final subjectSize = context.isMobile ? 10.0 : 8.5;
    final gradeSize = context.isMobile ? 10.0 : 8.5;
    final iconSize = context.isMobile ? 12.0 : 10.0;
    
    return GestureDetector(
      onTap: () {
        context.push('/teacher/${teacher.id}');
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(context.w(4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Teacher photo with gradient overlay
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Photo with Hero animation
                  Hero(
                    tag: 'teacher-${teacher.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(context.w(4)),
                        topRight: Radius.circular(context.w(4)),
                      ),
                      child: teacher.photoUrl != null
                          ? Image.network(
                              teacher.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _buildDefaultAvatar(context),
                            )
                          : _buildDefaultAvatar(context),
                    ),
                  ),

                  // Dark gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(context.w(4)),
                        topRight: Radius.circular(context.w(4)),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.primary.withValues(alpha: 0.5),
                          AppColors.primary.withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.6, 1.0],
                      ),
                    ),
                  ),

                  // Featured badge
                  if (teacher.isFeatured)
                    Positioned(
                      top: context.h(1),
                      right: context.w(2),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.w(2),
                          vertical: context.h(0.4),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(context.w(1.5)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              size: iconSize + 2,
                              color: AppColors.warning,
                            ),
                            SizedBox(width: context.w(1)),
                            Text(
                              'مميز',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: badgeSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Teacher name at bottom
                  Positioned(
                    bottom: context.h(1),
                    left: context.w(2),
                    right: context.w(2),
                    child: Text(
                      teacher.name,
                      style: TextStyle(
                        fontSize: nameSize,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Subjects & grades info
            Container(
              padding: EdgeInsets.all(context.w(2)),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(context.w(4)),
                  bottomRight: Radius.circular(context.w(4)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Subjects
                  if (teacher.subjects.isNotEmpty)
                    Wrap(
                      spacing: context.w(1),
                      runSpacing: context.h(0.5),
                      children: teacher.subjects.take(2).map((subjectId) {
                        final subject = SubjectModel.predefinedSubjects
                            .firstWhere(
                              (s) => s.id == subjectId,
                              orElse: () =>
                                  SubjectModel.predefinedSubjects.first,
                            );
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.w(1.5),
                            vertical: context.h(0.3),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(context.w(1)),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            subject.nameAr,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: subjectSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                  // Grades
                  if (teacher.grades.isNotEmpty) ...[
                    SizedBox(height: context.h(0.5)),
                    Row(
                      children: [
                        Icon(
                          Icons.school_outlined,
                          size: iconSize,
                          color: AppColors.primary.withValues(alpha: 0.6),
                        ),
                        SizedBox(width: context.w(1)),
                        Expanded(
                          child: Text(
                            teacher.grades.take(2).join(' • '),
                            style: TextStyle(
                              color: AppColors.primary.withValues(alpha: 0.7),
                              fontSize: gradeSize,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: Icon(
        Icons.person,
        size: context.isMobile ? context.icon(15) : context.icon(12),
        color: Colors.white,
      ),
    );
  }
}

