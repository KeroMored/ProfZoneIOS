import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../data/models/teacher_public_profile_model.dart';

/// The top of the teacher profile a student opens: the photo as a small
/// rounded square, the name with the thin orange rule, and the grade under it.
/// Same header language as the rest of the app, one step smaller.
class TeacherProfileHeader extends StatelessWidget {
  final TeacherPublicProfileModel teacher;
  final VoidCallback? onPhotoTap;

  const TeacherProfileHeader({
    super.key,
    required this.teacher,
    this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty;

    return Row(
      children: [
        GestureDetector(
          onTap: hasPhoto ? onPhotoTap : null,
          child: Container(
            width: 46,
            height: 46,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: hasPhoto
                ? CachedNetworkImage(
                    imageUrl: teacher.photoUrl!,
                    cacheKey: '${teacher.id}_profile',
                    fit: BoxFit.cover,
                    placeholder: (context, url) =>
                        Container(color: AppColors.surface),
                    errorWidget: (context, url, error) => const Icon(
                      Icons.person_rounded,
                      size: 22,
                      color: AppColors.primaryLight,
                    ),
                  )
                : const Icon(
                    Icons.person_rounded,
                    size: 22,
                    color: AppColors.primaryLight,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StudentPageHeader(
            title: teacher.name,
            subtitle: teacher.grades.isNotEmpty ? teacher.grades.first : null,
          ),
        ),
      ],
    );
  }
}
