import 'package:flutter/material.dart';
import '../../../../../core/utils/responsive_helper.dart';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';

import '../../../../../config/theme/app_colors.dart';

class StudentBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const StudentBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBottomNavigationBar.builder(
      itemCount: 5, // أضفنا تاب الـ Live
      tabBuilder: (int index, bool isActive) {
        // Define icons and labels for each tab
        final items = [
          {'icon': Icons.home_rounded, 'label': 'الرئيسية', 'color': AppColors.primary},
          {'icon': Icons.quiz_rounded, 'label': 'الامتحانات', 'color': Colors.purple},
          {'icon': Icons.videocam_rounded, 'label': 'Live', 'color': Colors.red},
          {'icon': Icons.qr_code_scanner_rounded, 'label': 'الحضور', 'color': AppColors.secondary},
          {'icon': Icons.settings_rounded, 'label': 'الإعدادات', 'color': AppColors.accent},
        ];

        final item = items[index];
        final color = item['color'] as Color;
        final icon = item['icon'] as IconData;
        final label = item['label'] as String;

        return Padding(
          padding: EdgeInsets.only(top: context.h(1)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Icon(
                icon,
                size: isActive ? context.icon(6.5) : context.icon(6),
                color: isActive ? color : Colors.grey.shade400,
              ),
              SizedBox(height: context.h(0.75)),
              // Label
              Text(
                label,
                style: TextStyle(
                  fontSize: context.f(2.75),
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isActive ? color : Colors.grey.shade600,
                ),
              ),
              SizedBox(height: context.h(0.5)),
              // Indicator
              Container(
                height: context.h(0.3125),
                width: isActive ? context.w(5) : 0,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(context.w(0.5)),
                ),
              ),
            ],
          ),
        );
      },
      activeIndex: currentIndex,
      onTap: onTap,
      gapLocation: GapLocation.none,
      notchSmoothness: NotchSmoothness.smoothEdge,
      leftCornerRadius: context.w(5),
      rightCornerRadius: context.w(5),
      backgroundColor: Colors.white,
     // splashColor: AppColors.primary.withValues(alpha: 0.15),
      splashSpeedInMilliseconds: 300,
      height: context.h(8.125),
      elevation: 10,
      shadow: BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: context.w(3.75),
        offset: Offset(0, -context.h(0.375)),
      ),
    );
  }
}

