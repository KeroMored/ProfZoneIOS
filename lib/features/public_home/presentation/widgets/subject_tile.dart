import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/subject_model.dart';

/// One subject on the student home: a white tile with a hairline border and a
/// tinted icon, small enough that the whole grid fits on one screen.
class SubjectTile extends StatelessWidget {
  final SubjectModel subject;
  final int teacherCount;

  const SubjectTile({
    super.key,
    required this.subject,
    required this.teacherCount,
  });

  @override
  Widget build(BuildContext context) {
    final iconSize = context.isMobile ? context.w(15) : context.w(12);
    final iconHeight = context.isMobile ? context.h(7.5) : context.h(5.5);
    final iconInnerSize =
        context.isMobile ? context.icon(7) : context.icon(5.5);
    final spacing = context.isMobile ? context.h(1) : context.h(0.6);
    final fontSize = context.isMobile ? context.f(3.2) : context.f(2.8);
    final padding = context.isMobile ? context.w(2) : context.w(1.5);

    return GestureDetector(
      onTap: () => context.push('/subject/${subject.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(context.w(4)),
          boxShadow: [
            BoxShadow(
              color: subject.color.withValues(alpha: 0.25),
              blurRadius: 2,
              spreadRadius: 0,
              offset: const Offset(3, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/subject/${subject.id}'),
            borderRadius: BorderRadius.circular(context.w(4)),
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: iconSize,
                    height: iconHeight,
                    decoration: BoxDecoration(
                      color: subject.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(context.w(2)),
                    ),
                    child: Center(
                      child: Icon(
                        subject.icon,
                        color: subject.color,
                        size: iconInnerSize,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing),
                  Flexible(
                    child: Text(
                      subject.nameAr,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
