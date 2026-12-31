// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/access_type.dart';
import '../screens/playlist_videos_screen.dart';
import '../screens/playlist_access_options_screen.dart'; // ✅ الشاشة الجديدة

class StudentPlaylistCard extends StatefulWidget {
  final PlaylistModel playlist;
  final String studentId;
  final List<String> studentGroupIds;
  final String teacherName;
  final bool isGuest;
  final bool isEnrolledStudent;
  final VoidCallback? onSubscriptionChanged;

  const StudentPlaylistCard({
    super.key,
    required this.playlist,
    required this.studentId,
    required this.studentGroupIds,
    required this.teacherName,
    this.isGuest = false,
    this.isEnrolledStudent = false,
    this.onSubscriptionChanged,
  });

  @override
  State<StudentPlaylistCard> createState() => _StudentPlaylistCardState();
}

class _StudentPlaylistCardState extends State<StudentPlaylistCard> {
  bool _isCheckingSubscription = false;
  bool _hasActiveSubscription = false;

  @override
  void initState() {
    super.initState();
    _checkActiveSubscription();
  }

  Future<void> _checkActiveSubscription() async {
    // للـ PAID playlists فقط نتحقق من الاشتراك
    if (widget.playlist.accessType == AccessType.PAID_FOR_ALL ||
        (widget.playlist.accessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED && widget.isGuest)) {
      setState(() {
        _isCheckingSubscription = true;
      });

      try {
        final deviceId = await _getDeviceId();
        
        final subscriptionsQuery = await FirebaseFirestore.instance
            .collection('playlist_subscriptions')
            .where('playlistId', isEqualTo: widget.playlist.id)
            .where('teacherId', isEqualTo: widget.playlist.teacherId)
            .where('status', isEqualTo: 'active')
            .where('isActive', isEqualTo: true)
            .where('deviceId', isEqualTo: deviceId)
            .limit(1)
            .get();
        
        if (mounted) {
          setState(() {
            _hasActiveSubscription = subscriptionsQuery.docs.isNotEmpty;
            _isCheckingSubscription = false;
          });
        }
      } catch (e) {
        print('Error checking subscription: $e');
        if (mounted) {
          setState(() {
            _isCheckingSubscription = false;
          });
        }
      }
    }
  }

  Future<String> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = '';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? '';
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceId = windowsInfo.deviceId;
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        deviceId = macInfo.systemGUID ?? '';
      } else if (Platform.isLinux) {
        final linuxInfo = await deviceInfo.linuxInfo;
        deviceId = linuxInfo.machineId ?? '';
      }
    } catch (e) {
      print('Error getting device ID: $e');
      deviceId = 'unknown';
    }

    return deviceId;
  }

  /// تحديد هل المستخدم له حق الوصول للبلاي ليست
  bool _hasAccess() {
    debugPrint('🔐 StudentPlaylistCard._hasAccess()');
    debugPrint('   Playlist: ${widget.playlist.title}');
    debugPrint('   Access Type: ${widget.playlist.accessType.name}');
    debugPrint('   Is Guest: ${widget.isGuest}');
    debugPrint('   Is Enrolled Student: ${widget.isEnrolledStudent}');
    debugPrint('   Has Active Subscription: $_hasActiveSubscription');
    
    switch (widget.playlist.accessType) {
      case AccessType.FREE_FOR_ALL:
        // مجاني للكل (طلاب + ضيوف)
        debugPrint('   ✅ Result: TRUE (FREE_FOR_ALL)');
        return true;
        
      case AccessType.FREE_FOR_ENROLLED:
        // مجاني للطلاب المسجلين فقط
        final result = !widget.isGuest && widget.isEnrolledStudent;
        debugPrint('   ${result ? "✅" : "❌"} Result: $result (FREE_FOR_ENROLLED)');
        return result;
        
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        // مجاني للطلاب، مدفوع للضيوف
        if (!widget.isGuest && widget.isEnrolledStudent) {
          debugPrint('   ✅ Result: TRUE (Enrolled student - free)');
          return true;
        }
        // للضيوف لازم اشتراك نشط
        debugPrint('   ${_hasActiveSubscription ? "✅" : "❌"} Result: $_hasActiveSubscription (Guest - needs subscription)');
        return _hasActiveSubscription;
        
      case AccessType.PAID_FOR_ALL:
        // مدفوع للجميع (لازم اشتراك نشط)
        debugPrint('   ${_hasActiveSubscription ? "✅" : "❌"} Result: $_hasActiveSubscription (PAID_FOR_ALL)');
        return _hasActiveSubscription;
    }
  }

  /// تحديد هل البلاي ليست تحتاج دفع
  bool _needsPayment() {
    switch (widget.playlist.accessType) {
      case AccessType.FREE_FOR_ALL:
        return false;
        
      case AccessType.FREE_FOR_ENROLLED:
        // محتاج اشتراك (مش دفع مباشر)
        return false;
        
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        // الضيوف محتاجين يدفعوا، الطلاب مجاني
        return widget.isGuest || !widget.isEnrolledStudent;
        
      case AccessType.PAID_FOR_ALL:
        // الكل محتاج يدفع
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    // إذا لسه بنتحقق من الاشتراك، نعرض loading
    if (_isCheckingSubscription) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }
    
    final hasAccess = _hasAccess();
    final needsPayment = _needsPayment();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: StudentUi.card(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
        onTap: hasAccess
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlaylistVideosScreen(
                      teacherId: widget.playlist.teacherId,
                      playlistId: widget.playlist.id,
                      playlistTitle: widget.playlist.title,
                      currentUserId: widget.studentId,
                      currentUserRole: 'student',
                      isGuest: false,
                      playlistAccessType: widget.playlist.accessType,
                    ),
                  ),
                );
              }
            : () {
                _showLockedDialog(context);
              },
        borderRadius: BorderRadius.circular(StudentUi.radiusCard),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: hasAccess
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      hasAccess
                          ? Icons.video_library_rounded
                          : Icons.lock_rounded,
                      size: 22,
                      color: hasAccess
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.playlist.title,
                          style: StudentUi.name.copyWith(
                            color: hasAccess
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.playlist.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.playlist.description,
                            style: StudentUi.meta,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            StudentChip(
                              icon: Icons.video_library_rounded,
                              label: '${widget.playlist.videoCount} فيديو',
                              color: AppColors.primary,
                            ),
                            if (needsPayment) ...[
                              const SizedBox(width: 6),
                              StudentChip(
                                icon: Icons.payments_rounded,
                                label:
                                    '${widget.playlist.price?.toStringAsFixed(0) ?? '0'} ج.م',
                                color: AppColors.secondaryDeep,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    hasAccess
                        ? Icons.arrow_forward_ios_rounded
                        : Icons.lock_rounded,
                    size: 13,
                    color: AppColors.textDisabled,
                  ),
                ],
              ),
            ),
            if (!hasAccess)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, size: 11, color: AppColors.error),
                      SizedBox(width: 4),
                      Text(
                        'مقفل',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLockedDialog(BuildContext context) async {
    // استخدام Screen بدل Dialog
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PlaylistAccessOptionsScreen(
          playlist: widget.playlist,
        ),
      ),
    );
    
    // إذا تم التفعيل بنجاح، نعمل refresh
    if (result == true) {
      _checkActiveSubscription();
      
      if (widget.onSubscriptionChanged != null) {
        widget.onSubscriptionChanged!();
      }
    }
  }

}

