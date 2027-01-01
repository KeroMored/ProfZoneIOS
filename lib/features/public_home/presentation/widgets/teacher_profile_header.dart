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

  /// Preview seam: a ready-made image for the photo slot (used to look at the
  /// frame with a real picture). When null the teacher's own photo is used.
  final Widget? photo;

  const TeacherProfileHeader({
    super.key,
    required this.teacher,
    this.onPhotoTap,
    this.photo,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty;
    final grade = teacher.grades.isNotEmpty ? teacher.grades.first : null;

    // The photo sits at the top of the page under the app bar, and the name,
    // the thin orange rule and the grade read under it — not beside the bar.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: hasPhoto ? onPhotoTap : null,
          child: Container(
            // حلقة بيضا رفيعة حوالين الصورة، فالحواف تبان نضيفة على خلفية
            // الصفحة، والصورة نفسها بتتقص من النص بالظبط.
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: photo ??
                  (hasPhoto
                      ? CachedNetworkImage(
                          imageUrl: teacher.photoUrl!,
                          cacheKey: '${teacher.id}_profile',
                          fit: BoxFit.cover,
                          alignment: Alignment(
                            0,
                            (teacher.photoAlignmentY ?? 0.0).clamp(-1.0, 1.0),
                          ),
                          placeholder: (context, url) => Container(
                            color: AppColors.primary.withValues(alpha: 0.05),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.primary.withValues(alpha: 0.06),
                            child: const Icon(
                              Icons.person_rounded,
                              size: 30,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.primary.withValues(alpha: 0.06),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 30,
                            color: AppColors.primaryLight,
                          ),
                        )),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 20,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.secondaryDeep,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                teacher.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: StudentUi.title,
              ),
            ),
          ],
        ),
        if (grade != null) ...[
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 27),
            child: Text(grade, style: StudentUi.meta),
          ),
        ],
      ],
    );
  }
}
