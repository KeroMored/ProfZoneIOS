import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/live_session_model.dart';
import '../cubit/live_streaming_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';

class StudentLivesScreen extends StatefulWidget {
  const StudentLivesScreen({super.key});

  @override
  State<StudentLivesScreen> createState() => _StudentLivesScreenState();
}

class _StudentLivesScreenState extends State<StudentLivesScreen>
    with WidgetsBindingObserver {
  /// مفيش listener دايم على اللايفات: قراءة واحدة، والتحديث بالزرار أو
  /// بالسحب لتحت أو أول ما الصفحة ترجع تظهر تاني.
  Future<void> _load() async {
    final authState = getIt<AuthCubit>().state;
    final studentId = authState is AuthAuthenticated ? authState.user.id : null;

    await context
        .read<LiveStreamingCubit>()
        .refreshStudentLiveSessions(studentId: studentId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // رجع للتطبيق بعد ما كان في الخلفية: بنقرا اللايفات مرة تانية.
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          'Lives المتاحة',
          style: TextStyle(
            fontSize: context.sp(18),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: () => _load(),
          ),
        ],
      ),
      body: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
        builder: (context, state) {
          if (state.isLoading && state.liveSessions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.error != null) {
            return _buildCenteredState(
              context,
              children: [
                Icon(
                  Icons.error_outline,
                  size: context.icon(15),
                  color: Colors.red,
                ),
                SizedBox(height: context.h(2)),
                Text(
                  state.error!,
                  style: TextStyle(fontSize: context.sp(14)),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: context.h(2)),
                ElevatedButton.icon(
                  onPressed: () => _load(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة'),
                ),
              ],
            );
          }

          final lives = state.liveSessions;

          if (lives.isEmpty) {
            return _buildCenteredState(
              context,
              children: [
                Icon(
                  Icons.videocam_off,
                  size: context.icon(15),
                  color: Colors.grey,
                ),
                SizedBox(height: context.h(2)),
                Text(
                  'لا توجد Lives متاحة حالياً',
                  style: TextStyle(
                    fontSize: context.sp(16),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.h(1)),
                Text(
                  'سيتم عرض الـ Lives الخاصة بمجموعاتك هنا',
                  style: TextStyle(
                    fontSize: context.sp(14),
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: context.h(1)),
                Text(
                  'اسحب لتحت أو اضغط على زرار التحديث لو المدرس نزّل لايف جديد',
                  style: TextStyle(
                    fontSize: context.sp(13),
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: () => _load(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(context.w(4)),
              itemCount: lives.length,
              itemBuilder: (context, index) {
                final live = lives[index];
                return _LiveCard(live: live, onReturn: _load);
              },
            ),
          );
        },
      ),
    );
  }

  /// حالة فاضية أو خطأ — لسه قابلة للسحب لتحت عشان التحديث يشتغل.
  Widget _buildCenteredState(
    BuildContext context, {
    required List<Widget> children,
  }) {
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.all(context.w(4)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: children,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  final LiveSessionModel live;

  /// بتتنادى لما الطالب يرجع من غرفة البث — بنحدّث القايمة ساعتها.
  final VoidCallback? onReturn;

  const _LiveCard({required this.live, this.onReturn});

  @override
  Widget build(BuildContext context) {
    final isLive = live.status == LiveStatus.live;
    final isScheduled = live.status == LiveStatus.scheduled;

    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: context.h(2)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: isLive ? () => _joinLive(context) : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(context.w(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  // Live indicator
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'مباشر',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: context.sp(12),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isScheduled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'مجدول',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: context.sp(12),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    live.teacherName,
                    style: TextStyle(
                      fontSize: context.sp(12),
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.h(1.5)),

              // Title
              Text(
                live.title,
                style: TextStyle(
                  fontSize: context.sp(16),
                  fontWeight: FontWeight.bold,
                ),
              ),

              // Description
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

              // Action button
              if (isLive)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _joinLive(context),
                    icon: const Icon(Icons.videocam),
                    label: const Text('انضمام'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: context.h(1.5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              if (isScheduled && live.scheduledAt != null)
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 16,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatScheduledTime(live.scheduledAt!),
                      style: TextStyle(
                        fontSize: context.sp(12),
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// بيفتح غرفة البث. لو الغرفة رجعت برسالة، معناها إن البث خلص أو المدرس
  /// خرج والطالب اتطلّع لوحده — بنوريه السبب وهو راجع على صفحة اللايفات.
  Future<void> _joinLive(BuildContext context) async {
    final message = await context.push<String>('/student-live-room/${live.id}');

    onReturn?.call();

    if (!context.mounted || message == null || message.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  String _formatScheduledTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays == 0) {
      return 'اليوم الساعة ${_formatTime(dateTime)}';
    } else if (difference.inDays == 1) {
      return 'غداً الساعة ${_formatTime(dateTime)}';
    } else {
      return '${dateTime.day}/${dateTime.month} الساعة ${_formatTime(dateTime)}';
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'م' : 'ص';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
