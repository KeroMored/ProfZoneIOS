import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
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
    final iconSize = context.isMobile ? context.w(13) : context.w(11);
    final iconHeight = context.isMobile ? context.h(6) : context.h(5);
    final iconInnerSize =
        context.isMobile ? context.icon(5.6) : context.icon(4.6);
    final spacing = context.isMobile ? context.h(0.8) : context.h(0.5);
    final fontSize = context.isMobile ? context.f(2.8) : context.f(2.5);
    final padding = context.isMobile ? context.w(2) : context.w(1.5);

    return GestureDetector(
      onTap: () => context.push('/subject/${subject.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/subject/${subject.id}'),
            borderRadius: BorderRadius.circular(14),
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
                      color: subject.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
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
                        color: AppColors.textPrimary,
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
