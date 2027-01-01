import 'package:flutter/material.dart';

import 'exam_kit.dart';

/// Section container used across the exams module: flat white surface with a
/// hairline border, a small tinted icon tile and a tight title.
class ExamSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  const ExamSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ExamSection(title: title, icon: icon, children: children);
  }
}
