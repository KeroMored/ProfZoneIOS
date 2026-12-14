import 'package:flutter/material.dart';

import '../../../../../config/theme/app_colors.dart';
import '../../../../../config/theme/app_theme.dart';
import '../../../../../core/utils/responsive_helper.dart';

/// Floating pill navigation — premium light.
///
/// Same API as before (currentIndex + onTap), so it drops straight into the
/// dashboard's `bottomNavigationBar` slot. Instead of a full-width bar with a
/// hard top edge, it is a white pill that floats over the page, with the
/// active tab in deep teal and a small dot under it.
class StudentBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const StudentBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_NavItem> _items = [
    _NavItem(icon: Icons.home_rounded, label: 'الرئيسية'),
    _NavItem(icon: Icons.quiz_rounded, label: 'الامتحانات'),
    _NavItem(icon: Icons.qr_code_scanner_rounded, label: 'الحضور'),
    _NavItem(icon: Icons.settings_rounded, label: 'الإعدادات'),
  ];

  @override
  Widget build(BuildContext context) {
    final double pillHeight = context.h(7.8);

    // NOTE: this sits in the Scaffold's bottomNavigationBar slot, which hands
    // its child the full screen height as a maximum. Anything that expands
    // (Center, Align without a factor, Expanded) therefore makes the bar take
    // the whole screen and the pill ends up floating in the middle of the page.
    // The pill must size itself to its own height, so no Center here.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        0,
        context.w(4),
        context.h(1.2),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                height: pillHeight,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(pillHeight / 2),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTheme.floatShadow,
                ),
                padding: EdgeInsets.symmetric(horizontal: context.w(1.5)),
                child: Row(
                  children: List.generate(_items.length, (index) {
                    final isActive = index == currentIndex;
                    return Expanded(
                      child: _NavButton(
                        item: _items[index],
                        isActive: isActive,
                        onTap: () => onTap(index),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = isActive ? AppColors.primary : AppColors.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.symmetric(vertical: context.h(0.9)),
        decoration: BoxDecoration(
          color: isActive ? AppColors.surfaceTint : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              scale: isActive ? 1.06 : 1,
              child: Icon(
                item.icon,
                size: context.icon(5.6),
                color: color,
              ),
            ),
            SizedBox(height: context.h(0.4)),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(2.6),
                height: 1.1,
                letterSpacing: 0,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            SizedBox(height: context.h(0.35)),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: context.h(0.35),
              width: isActive ? context.w(1.4) : 0,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}
