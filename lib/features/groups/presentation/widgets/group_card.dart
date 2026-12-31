import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../data/models/group_model.dart';

/// One group on the groups page.
///
/// The name appears once, as the first line. Grade / subject only show when
/// they add something the name does not already contain, and the description
/// only when it is different from both, so nothing is repeated. The day and the
/// time are the second thing the eye lands on, and the whole card is compact
/// enough that several groups fit on one screen.
class GroupCard extends StatelessWidget {
  final GroupModel group;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onArchive;

  const GroupCard({
    super.key,
    required this.group,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onArchive,
  });

  @override
  Widget build(BuildContext context) {
    final name = group.name.trim();

    // The group name is exactly what the teacher typed when creating the group
    // (grade + day + time), so the card shows it once and nothing repeats it.
    final description = group.description?.trim() ?? '';
    final showDescription = description.isNotEmpty && !name.contains(description);

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: TeacherSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (showDescription) ...[
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textDisabled,
                        height: 1.3,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (group.dayOfWeek.trim().isNotEmpty)
                        TeacherInfoChip(
                          icon: Icons.calendar_today_rounded,
                          label: group.dayOfWeek.trim(),
                          tone: TeacherTone.brand,
                        ),
                      if (group.dayOfWeek.trim().isNotEmpty &&
                          group.time.trim().isNotEmpty)
                        const SizedBox(width: 8),
                      if (group.time.trim().isNotEmpty)
                        TeacherInfoChip(
                          icon: Icons.access_time_rounded,
                          label: group.time.trim(),
                          tone: TeacherTone.warm,
                        ),
                      const Spacer(),
                      if (group.isArchived)
                        const TeacherStatusPill(
                          label: 'مؤرشفة',
                          tone: TeacherTone.neutral,
                          icon: Icons.archive_rounded,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // عمود واحد على الشمال: القائمة فوق والسهم تحت، فالاتنين على
            // نفس الخط بدل ما يبقوا متزحلقين.
            SizedBox(
              width: 30,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildPopupMenu(context),
                  if (!group.isArchived)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: AppColors.textDisabled,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopupMenu(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      splashRadius: 18,
      tooltip: '',
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 20,
          color: AppColors.textSecondary,
        ),
      ),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            onEdit();
            break;
          case 'archive':
            onArchive();
            break;
          case 'delete':
            onDelete();
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18, color: AppColors.primary),
              SizedBox(width: 10),
              Text('تعديل'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'archive',
          child: Row(
            children: [
              Icon(
                group.isArchived
                    ? Icons.unarchive_rounded
                    : Icons.archive_rounded,
                size: 18,
                color: AppColors.secondary,
              ),
              const SizedBox(width: 10),
              Text(group.isArchived ? 'إلغاء الأرشفة' : 'أرشفة'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 18, color: AppColors.error),
              SizedBox(width: 10),
              Text('حذف', style: TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }
}
