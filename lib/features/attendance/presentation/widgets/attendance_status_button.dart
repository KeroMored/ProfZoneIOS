import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../data/models/attendance_record_model.dart';

class AttendanceStatusButton extends StatelessWidget {
  final AttendanceStatus status;
  final bool isSelected;
  final VoidCallback onTap;

  const AttendanceStatusButton({
    super.key,
    required this.status,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.w(2)),
      child: Container(
        width: context.w(9),
        height: context.w(9),
        decoration: BoxDecoration(
          color: isSelected
              ? _getColor(status)
              : _getColor(status).withOpacity(0.1),
          borderRadius: BorderRadius.circular(context.w(2)),
          border: Border.all(
            color: isSelected ? _getColor(status) : Colors.transparent,
            width: context.w(0.5),
          ),
        ),
        child: Icon(
          _getIcon(status),
          color: isSelected ? Colors.white : _getColor(status),
          size: context.icon(4.5),
        ),
      ),
    );
  }

  Color _getColor(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return Colors.green;
      case AttendanceStatus.absent:
        return Colors.red;
      case AttendanceStatus.late:
        return Colors.orange;
      case AttendanceStatus.excused:
        return Colors.blue;
    }
  }

  IconData _getIcon(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return Icons.check;
      case AttendanceStatus.absent:
        return Icons.close;
      case AttendanceStatus.late:
        return Icons.access_time;
      case AttendanceStatus.excused:
        return Icons.info_outline;
    }
  }
}
