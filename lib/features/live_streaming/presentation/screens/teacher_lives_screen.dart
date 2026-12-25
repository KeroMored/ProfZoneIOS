import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../groups/presentation/cubit/groups_cubit.dart';
import '../cubit/live_streaming_cubit.dart';
import '../../data/models/live_session_model.dart';
import 'create_live_screen.dart';
import 'teacher_live_room_screen.dart';
import 'live_attendance_screen.dart';

class TeacherLivesScreen extends StatefulWidget {
  const TeacherLivesScreen({super.key});

  @override
  State<TeacherLivesScreen> createState() => _TeacherLivesScreenState();
}

class _TeacherLivesScreenState extends State<TeacherLivesScreen> {
  @override
  void initState() {
    super.initState();
    _loadLives();
  }

  void _loadLives() {
    final teacherId = FirebaseAuth.instance.currentUser?.uid;
    if (teacherId != null) {
      context.read<LiveStreamingCubit>().loadTeacherLiveSessions(teacherId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lives'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLives,
          ),
        ],
      ),
      body: BlocConsumer<LiveStreamingCubit, LiveStreamingState>(
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: Colors.red,
              ),
            );
          }
          if (state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message!)),
            );
            context.read<LiveStreamingCubit>().clearMessage();
          }
        },
        builder: (context, state) {
          if (state.isLoading && state.liveSessions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.liveSessions.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async => _loadLives(),
            child: ListView.builder(
              padding: EdgeInsets.all(context.w(4)),
              itemCount: state.liveSessions.length,
              itemBuilder: (context, index) {
                final live = state.liveSessions[index];
                return _buildLiveCard(context, live);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateLiveDialog(context),
        icon: const Icon(Icons.video_call),
        label: const Text('إنشاء Live'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.video_call_outlined,
            size: context.w(20),
            color: Colors.grey,
          ),
          SizedBox(height: context.h(2)),
          Text(
            'لا توجد Lives',
            style: TextStyle(
              fontSize: context.sp(18),
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: context.h(1)),
          Text(
            'ابدأ أول Live لك الآن!',
            style: TextStyle(
              fontSize: context.sp(14),
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveCard(BuildContext context, LiveSessionModel live) {
    final statusColor = _getStatusColor(live.status);
    final statusText = _getStatusText(live.status);

    return Card(
      margin: EdgeInsets.only(bottom: context.h(2)),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _handleLiveTap(context, live),
        onLongPress: () => _confirmDeleteLive(context, live),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(context.w(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      live.title,
                      style: TextStyle(
                        fontSize: context.sp(16),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(3),
                      vertical: context.h(0.5),
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (live.status == LiveStatus.live)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: context.sp(12),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (live.description != null) ...[
                SizedBox(height: context.h(1)),
                Text(
                  live.description!,
                  style: TextStyle(
                    fontSize: context.sp(14),
                    color: Colors.grey[600],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              SizedBox(height: context.h(2)),

              // Info row
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: context.sp(14),
                    color: Colors.grey,
                  ),
                  SizedBox(width: context.w(1)),
                  Text(
                    _getTimeText(live),
                    style: TextStyle(
                      fontSize: context.sp(12),
                      color: Colors.grey[600],
                    ),
                  ),
                  if (live.status == LiveStatus.live) ...[
                    SizedBox(width: context.w(4)),
                    Icon(
                      Icons.people,
                      size: context.sp(14),
                      color: Colors.grey,
                    ),
                    SizedBox(width: context.w(1)),
                    Text(
                      '${live.viewerCount} مشاهد',
                      style: TextStyle(
                        fontSize: context.sp(12),
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),

              // Actions
              SizedBox(height: context.h(2)),
              Row(
                children: [
                  if (live.status == LiveStatus.scheduled) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startLive(context, live),
                        icon: const Icon(Icons.play_arrow, size: 20),
                        label: const Text('بدء الـ Live'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                  if (live.status == LiveStatus.live) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _joinLive(context, live),
                        icon: const Icon(Icons.videocam, size: 20),
                        label: const Text('الانضمام'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: context.w(2)),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _endLive(context, live),
                        icon: const Icon(Icons.stop, size: 20),
                        label: const Text('إنهاء الـ Live'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                  if (live.status == LiveStatus.ended) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _viewAttendance(context, live),
                        icon: const Icon(Icons.people, size: 20),
                        label: const Text('الحضور'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(LiveStatus status) {
    switch (status) {
      case LiveStatus.scheduled:
        return Colors.blue;
      case LiveStatus.live:
        return Colors.red;
      case LiveStatus.ended:
        return Colors.grey;
    }
  }

  String _getStatusText(LiveStatus status) {
    switch (status) {
      case LiveStatus.scheduled:
        return 'مجدول';
      case LiveStatus.live:
        return 'مباشر';
      case LiveStatus.ended:
        return 'انتهى';
    }
  }

  String _getTimeText(LiveSessionModel live) {
    if (live.status == LiveStatus.live && live.startedAt != null) {
      return 'بدأ ${timeago.format(live.startedAt!, locale: 'ar')}';
    } else if (live.status == LiveStatus.ended && live.endedAt != null) {
      return 'انتهى ${timeago.format(live.endedAt!, locale: 'ar')}';
    } else if (live.scheduledAt != null) {
      return 'مجدول ${timeago.format(live.scheduledAt!, locale: 'ar')}';
    }
    return 'تم الإنشاء ${timeago.format(live.createdAt, locale: 'ar')}';
  }

  void _showCreateLiveDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => MultiBlocProvider(
        providers: [
          BlocProvider.value(
            value: context.read<LiveStreamingCubit>(),
          ),
          BlocProvider(
            create: (_) => getIt<GroupsCubit>(),
          ),
        ],
        child: const CreateLiveScreen(),
      ),
    );
  }

  /// الضغط المطوّل على كارت اللايف بيفتح تأكيد الحذف — لصاحب اللايف بس.
  Future<void> _confirmDeleteLive(
    BuildContext context,
    LiveSessionModel live,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || live.teacherId != uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحذف متاح لصاحب الـ Live بس')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الـ Live'),
        content: const Text(
          'هيتحذف الـ Live نهائيًا ومعاه كل سجلات الحضور بتاعته، ومش هيظهر تاني في القائمة. متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final cubit = context.read<LiveStreamingCubit>();
    await cubit.deleteLiveSession(live.id);
    if (!mounted) return;

    final error = cubit.state.error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'تم حذف الـ Live'),
        backgroundColor: error == null ? null : Colors.red,
      ),
    );
  }

  void _handleLiveTap(BuildContext context, LiveSessionModel live) {
    if (live.status == LiveStatus.live) {
      _joinLive(context, live);
    } else if (live.status == LiveStatus.ended) {
      _viewAttendance(context, live);
    }
  }

  Future<void> _startLive(BuildContext context, LiveSessionModel live) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بدء الـ Live'),
        content: const Text('هل تريد بدء الـ Live الآن؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('بدء'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<LiveStreamingCubit>().startLiveSession(live.id);
      if (mounted) {
        _joinLive(context, live);
      }
    }
  }

  void _joinLive(BuildContext context, LiveSessionModel live) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (routeContext) => BlocProvider.value(
          value: context.read<LiveStreamingCubit>(),
          child: TeacherLiveRoomScreen(liveSession: live),
        ),
      ),
    );
  }

  Future<void> _endLive(BuildContext context, LiveSessionModel live) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء الـ Live'),
        content: const Text(
            'هل تريد إنهاء الـ Live؟ لن يتمكن الطلاب من الدخول بعد ذلك.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<LiveStreamingCubit>().endLiveSession(live.id);
    }
  }

  void _viewAttendance(BuildContext context, LiveSessionModel live) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveAttendanceScreen(liveSession: live),
      ),
    );
  }
}
