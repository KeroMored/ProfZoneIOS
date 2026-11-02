// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../data/models/group_model.dart';

class GroupsFilterBar extends StatelessWidget {
  final String? selectedGrade;
  final GroupStatus? selectedStatus;
  final Function(String?) onGradeChanged;
  final Function(GroupStatus?) onStatusChanged;
  final String teacherId;

  const GroupsFilterBar({
    super.key,
    required this.selectedGrade,
    required this.selectedStatus,
    required this.onGradeChanged,
    required this.onStatusChanged,
    required this.teacherId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(4), vertical: context.h(1.5)),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: context.w(1),
            offset: Offset(0, context.h(0.25)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildGradeFilter(context),
          ),
          SizedBox(width: context.w(3)),
          Expanded(
            child: _buildStatusFilter(context),
          ),
        ],
      ),
    );
  }

  Widget _buildGradeFilter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: selectedGrade,
          isExpanded: true,
          hint: const Row(
            children: [
              Icon(Icons.filter_list, size: 20),
              SizedBox(width: 8),
              Text('All Grades'),
            ],
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('All Grades'),
            ),
            ...List.generate(
              12,
              (index) => DropdownMenuItem<String>(
                value: 'Grade ${index + 1}',
                child: Text('Grade ${index + 1}'),
              ),
            ),
          ],
          onChanged: onGradeChanged,
        ),
      ),
    );
  }

  Widget _buildStatusFilter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<GroupStatus?>(
          value: selectedStatus,
          isExpanded: true,
          hint: const Row(
            children: [
              Icon(Icons.visibility, size: 20),
              SizedBox(width: 8),
              Text('All Status'),
            ],
          ),
          items: const [
            DropdownMenuItem<GroupStatus?>(
              value: null,
              child: Text('All Status'),
            ),
            DropdownMenuItem<GroupStatus>(
              value: GroupStatus.active,
              child: Text('Active'),
            ),
            DropdownMenuItem<GroupStatus>(
              value: GroupStatus.archived,
              child: Text('Archived'),
            ),
          ],
          onChanged: onStatusChanged,
        ),
      ),
    );
  }
}
