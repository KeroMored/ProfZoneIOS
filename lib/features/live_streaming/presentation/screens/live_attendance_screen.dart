import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/live_attendance_model.dart';
import '../../data/models/live_session_model.dart';
import '../cubit/live_streaming_cubit.dart';

/// حضور البث — بيتقري من lives/{liveId}/attendance/{uid}
/// اللي بتكتبه Cloud Functions من أحداث LiveKit.
class LiveAttendanceScreen extends StatefulWidget {
  final LiveSessionModel liveSession;

  const LiveAttendanceScreen({super.key, required this.liveSession});

  @override
  State<LiveAttendanceScreen> createState() => _LiveAttendanceScreenState();
}

class _LiveAttendanceScreenState extends State<LiveAttendanceScreen> {
  final Map<String, String> _nameCache = {};

  @override
  void initState() {
    super.initState();
    context.read<LiveStreamingCubit>().loadAttendance(widget.liveSession.id);
  }

  // ==================== الأسماء ====================

  Future<String> _studentName(String uid) {
    final cached = _nameCache[uid];
    if (cached != null) return Future.value(cached);
    return _resolveName(uid).then((name) {
      _nameCache[uid] = name;
      return name;
    }).catchError((_) => 'طالب');
  }

  /// نفس ترتيب شاشة الأيادي: الطالب بيدخل anonymous فمستنده في users
  /// متسجل بـ studentCode، والربط عن طريق currentAuthUid.
  Future<String> _resolveName(String uid) async {
    final firestore = FirebaseFirestore.instance;
    Map<String, dynamic>? data;

    final byAuthUid = await firestore
        .collection('users')
        .where('currentAuthUid', isEqualTo: uid)
        .limit(1)
        .get();

    if (byAuthUid.docs.isNotEmpty) {
      data = byAuthUid.docs.first.data();
    } else {
      final direct = await firestore.collection('users').doc(uid).get();
      if (direct.exists) data = direct.data();
    }

    final raw = (data?['name'] ??
        data?['studentName'] ??
        data?['fullName'] ??
        data?['displayName'] ??
        '') as String;
    final name = raw.trim();
    return name.isEmpty ? 'طالب' : name;
  }

  // ==================== الحسابات ====================

  bool get _isLiveNow => widget.liveSession.status == LiveStatus.live;

  /// مدة البث نفسه: من startedAt لـ endedAt (أو للوقت الحالي لو لسه شغال).
  Duration _liveDuration() {
    final started = widget.liveSession.startedAt;
    if (started == null) return Duration.zero;
    final ended =
        widget.liveSession.endedAt ?? (_isLiveNow ? DateTime.now() : null);
    if (ended == null) return Duration.zero;
    final diff = ended.difference(started);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// مدة حضور الطالب: totalMinutes من الدالة، وإلا نحسبها من joinedAt.
  Duration _attendanceDuration(LiveAttendanceModel item) {
    if (item.totalMinutes > 0) {
      return Duration(minutes: item.totalMinutes);
    }
    final joined = item.joinedAt;
    if (joined == null) return Duration.zero;
    final end = item.leftAt ?? (_isLiveNow ? DateTime.now() : null);
    if (end == null) return Duration.zero;
    final diff = end.difference(joined);
    return diff.isNegative ? Duration.zero : diff;
  }

  // ==================== التنسيق ====================

  String _formatClock(DateTime time) {
    final hour24 = time.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour12:$minute ${hour24 < 12 ? 'ص' : 'م'}';
  }

  String _formatDuration(Duration duration) {
    final totalMinutes = duration.inMinutes;
    if (totalMinutes < 1) return 'أقل من دقيقة';

    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (hours == 0) return '$minutes ${_minutesWord(minutes)}';
    if (minutes == 0) return '$hours ${_hoursWord(hours)}';
    return '$hours ${_hoursWord(hours)} و$minutes ${_minutesWord(minutes)}';
  }

  String _minutesWord(int value) {
    if (value == 1) return 'دقيقة';
    if (value == 2) return 'دقيقتين';
    if (value >= 3 && value <= 10) return 'دقايق';
    return 'دقيقة';
  }

  String _hoursWord(int value) {
    if (value == 1) return 'ساعة';
    if (value == 2) return 'ساعتين';
    if (value >= 3 && value <= 10) return 'ساعات';
    return 'ساعة';
  }

  // ==================== الواجهة ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F14),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'حضور البث',
          style: TextStyle(
            color: Colors.white,
            fontSize: context.sp(16),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => context
                .read<LiveStreamingCubit>()
                .loadAttendance(widget.liveSession.id),
          ),
        ],
      ),
      body: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
        builder: (context, state) {
          if (state.isLoadingAttendance && state.attendance.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white70),
            );
          }

          final items = [...state.attendance]..sort((a, b) {
              final aTime = a.joinedAt?.millisecondsSinceEpoch ?? 0;
              final bTime = b.joinedAt?.millisecondsSinceEpoch ?? 0;
              return aTime.compareTo(bTime);
            });

          return RefreshIndicator(
            color: AppColors.accentLight,
            backgroundColor: const Color(0xFF161C24),
            onRefresh: () async => context
                .read<LiveStreamingCubit>()
                .loadAttendance(widget.liveSession.id),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                context.w(4),
                context.h(1.5),
                context.w(4),
                context.h(3),
              ),
              children: [
                _buildSummaryCard(items.length),
                SizedBox(height: context.h(2)),
                if (items.isEmpty)
                  _buildEmptyState()
                else ...[
                  Text(
                    'قائمة الحضور',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: context.sp(12),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: context.h(1)),
                  ...items.map(_buildAttendanceCard),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(int attendees) {
    final liveDuration = _liveDuration();

    return Container(
      padding: EdgeInsets.all(context.w(4)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.videocam_rounded,
                  color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.liveSession.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: context.sp(13),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_isLiveNow)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'شغال دلوقتي',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: context.sp(9.5),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: context.h(1.6)),
          Row(
            children: [
              Expanded(
                child: _summaryStat(
                  icon: Icons.people_alt_rounded,
                  label: 'عدد الحضور',
                  value: attendees == 0 ? 'مفيش' : '$attendees طالب',
                ),
              ),
              Container(
                width: 1,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: Colors.white24,
              ),
              Expanded(
                child: _summaryStat(
                  icon: Icons.timer_outlined,
                  label: 'مدة البث',
                  value: liveDuration == Duration.zero
                      ? '—'
                      : _formatDuration(liveDuration),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white54, size: 13),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(color: Colors.white54, fontSize: context.sp(10)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.sp(13.5),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.h(6)),
      child: Column(
        children: [
          const Icon(Icons.people_outline_rounded,
              size: 56, color: Colors.white24),
          SizedBox(height: context.h(2)),
          Text(
            'مفيش حضور',
            style: TextStyle(
              color: Colors.white,
              fontSize: context.sp(15),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: context.h(1)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.w(8)),
            child: Text(
              'الحضور بيتسجّل أوتوماتيك لما الطالب يدخل البث. البثوث اللي اتقفلت قبل تفعيل التسجيل هتفضل فاضية.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white38,
                fontSize: context.sp(11),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(LiveAttendanceModel item) {
    final duration = _attendanceDuration(item);
    final joinedAt = item.joinedAt;
    final joinsCount = item.joins.length;
    final stillIn = item.leftAt == null;

    return Container(
      margin: EdgeInsets.only(bottom: context.h(1.2)),
      padding: EdgeInsets.symmetric(
        horizontal: context.w(3.5),
        vertical: context.h(1.4),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF161C24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.accent.withValues(alpha: 0.2),
            child: const Icon(Icons.person_rounded,
                color: AppColors.accentLight, size: 19),
          ),
          SizedBox(width: context.w(3)),
          Expanded(
            child: FutureBuilder<String>(
              future: _studentName(item.studentId),
              builder: (context, snapshot) {
                final name = snapshot.data ?? '...';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.sp(13),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (joinedAt != null) 'انضم ${_formatClock(joinedAt)}',
                        if (joinsCount > 1) 'دخل $joinsCount مرات',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: context.sp(10),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(width: context.w(2)),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.38,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'حضر ${_formatDuration(duration)}',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: AppColors.accentLight,
                    fontSize: context.sp(11.5),
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                if (stillIn) ...[
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color:
                              _isLiveNow ? Colors.greenAccent : Colors.white38,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isLiveNow ? 'لسه في البث' : 'من غير خروج مسجّل',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: context.sp(9.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
