import 'package:flutter/material.dart';

import '../../../../shared/widgets/teacher/teacher_controls.dart';

class GroupsEmptyState extends StatelessWidget {
  final VoidCallback onCreatePressed;

  const GroupsEmptyState({
    super.key,
    required this.onCreatePressed,
  });

  @override
  Widget build(BuildContext context) {
    return TeacherEmptyState(
      icon: Icons.group_work_outlined,
      title: 'لسه مفيش مجموعات',
      subtitle: 'اعمل أول مجموعة وابدأ تضيف طلابك',
      action: TeacherButton(
        label: 'مجموعة جديدة',
        icon: Icons.add_rounded,
        expanded: false,
        onPressed: onCreatePressed,
      ),
    );
  }
}
