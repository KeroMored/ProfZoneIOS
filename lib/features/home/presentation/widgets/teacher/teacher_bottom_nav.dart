import 'package:flutter/material.dart';
import '../../../../../core/utils/responsive_helper.dart';
import '../../../../../config/theme/app_colors.dart';

class TeacherBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const TeacherBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: context.w(3.75),
            offset: Offset(0, -context.h(0.375)),
          ),
        ],
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(context.w(5)),
          topRight: Radius.circular(context.w(5)),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(context.w(5)),
          topRight: Radius.circular(context.w(5)),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedFontSize: context.f(2.75),
          unselectedFontSize: context.f(2.75),
          iconSize: context.icon(6),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'الرئيسية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_rounded),
              label: 'المجموعات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_rounded),
              label: 'الطلاب',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_rounded),
              label: 'التحليلات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.more_horiz_rounded),
              label: 'المزيد',
            ),
          ],
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey.shade600,
        ),
      ),
    );
  }
}

