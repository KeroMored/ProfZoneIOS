import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/student_model.dart';

class StudentsFilterBar extends StatelessWidget {
  final StudentStatus? currentStatus;
  final String? currentGrade;
  final Function({StudentStatus? status, String? grade}) onFilter;

  const StudentsFilterBar({
    super.key,
    this.currentStatus,
    this.currentGrade,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.surface,
      child: Row(
        children: [
          Expanded(
            child: _buildStatusFilter(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildGradeFilter(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilter(BuildContext context) {
    return PopupMenuButton<StudentStatus?>(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: currentStatus != null
                ? AppColors.primary
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              currentStatus != null
                  ? currentStatus!.name.toUpperCase()
                  : 'All Status',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: currentStatus != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Icon(
              Icons.arrow_drop_down,
              size: 20,
              color: currentStatus != null
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ],
        ),
      ),
      onSelected: (status) {
        onFilter(status: status);
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: null,
          child: Text('All Status'),
        ),
        ...StudentStatus.values.map((status) {
          return PopupMenuItem(
            value: status,
            child: Text(status.name.toUpperCase()),
          );
        }),
      ],
    );
  }

  Widget _buildGradeFilter(BuildContext context) {
    final grades = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12'];

    return PopupMenuButton<String?>(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color:
                currentGrade != null ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              currentGrade != null ? 'Grade $currentGrade' : 'All Grades',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: currentGrade != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Icon(
              Icons.arrow_drop_down,
              size: 20,
              color: currentGrade != null
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ],
        ),
      ),
      onSelected: (grade) {
        onFilter(grade: grade);
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: null,
          child: Text('All Grades'),
        ),
        ...grades.map((grade) {
          return PopupMenuItem(
            value: grade,
            child: Text('Grade $grade'),
          );
        }),
      ],
    );
  }
}
