import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../../core/utils/responsive_helper.dart';
import '../../../../../config/theme/app_colors.dart';

/// The teacher bottom bar. Four tabs plus a notifications bell that opens the
/// notifications page instead of switching tab; the bell carries a small dot
/// while something newer than the last visit exists.
class TeacherBottomNav extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final String? teacherId;
  final VoidCallback? onNotificationsTap;

  /// Test/preview seam: when null the dot follows the notifications data.
  final bool? hasUnread;

  const TeacherBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.teacherId,
    this.onNotificationsTap,
    this.hasUnread,
  });

  @override
  State<TeacherBottomNav> createState() => _TeacherBottomNavState();
}

class _TeacherBottomNavState extends State<TeacherBottomNav> {
  Timer? _timer;
  bool _hasUnread = false;
  DateTime? _lastSeenAt;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refreshUnread(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// One small read: the newest unread notification. The dot shows while there
  /// is one newer than the last time the page was opened.
  Future<void> _refreshUnread() async {
    final teacherId = widget.teacherId;
    if (teacherId == null || teacherId.isEmpty) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('user_notifications')
          .doc(teacherId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (!mounted) return;

      bool hasUnread = false;
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        final lastSeen = _lastSeenAt;
        hasUnread = createdAt == null ||
            lastSeen == null ||
            createdAt.isAfter(lastSeen);
      }

      if (hasUnread != _hasUnread) {
        setState(() => _hasUnread = hasUnread);
      }
    } catch (_) {
      // A failed check just leaves the dot as it was.
    }
  }

  void _handleTap(int index) {
    if (index == 3) {
      setState(() {
        _hasUnread = false;
        _lastSeenAt = DateTime.now();
      });
      widget.onNotificationsTap?.call();
      return;
    }
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final showDot = widget.hasUnread ?? _hasUnread;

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
          currentIndex: widget.currentIndex,
          onTap: _handleTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedFontSize: context.f(2.75),
          unselectedFontSize: context.f(2.75),
          iconSize: context.icon(6),
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'الرئيسية',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.groups_rounded),
              label: 'المجموعات',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.people_rounded),
              label: 'الطلاب',
            ),
            BottomNavigationBarItem(
              icon: NotificationBellNavIcon(showDot: showDot),
              label: 'الإشعارات',
            ),
            const BottomNavigationBarItem(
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

/// The bell icon used in the teacher bottom bar, with an optional red dot.
class NotificationBellNavIcon extends StatelessWidget {
  final bool showDot;

  const NotificationBellNavIcon({super.key, this.showDot = false});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.notifications_rounded),
        if (showDot)
          PositionedDirectional(
            top: -1,
            end: -2,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.4),
              ),
            ),
          ),
      ],
    );
  }
}
