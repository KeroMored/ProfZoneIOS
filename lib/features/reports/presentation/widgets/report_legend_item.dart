import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

/// Reusable legend item for chart widgets
class ReportLegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const ReportLegendItem({
    super.key,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: context.w(4),
          height: context.w(4),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: context.spacing.xs),
        Text(label, style: TextStyle(fontSize: context.f(3.5))),
      ],
    );
  }
}

