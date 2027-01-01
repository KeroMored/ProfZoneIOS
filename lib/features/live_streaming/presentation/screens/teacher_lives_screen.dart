import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../widgets/teacher_live_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  /// بنجيب 10 لايفات في المرة، وأول ما نوصل لآخر القايمة بنجيب الـ10 اللي بعدهم.
  final ScrollController _scrollController = ScrollController();
  String? _teacherId;

  @override
  void initState() {
    super.initState();
    _teacherId = FirebaseAuth.instance.currentUser?.uid;
    _scrollController.addListener(_onScroll);
    _loadLives();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    // قبل آخر 300 بكسل بنطلب الصفحة اللي بعدها بدري شوية عشان السكرول ما يعلّقش
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  void _loadLives() {
    final teacherId = _teacherId ?? FirebaseAuth.instance.currentUser?.uid;
    if (teacherId == null) return;
    _teacherId = teacherId;
    context.read<LiveStreamingCubit>().loadTeacherLiveSessions(teacherId);
  }

  void _loadMore() {
    final teacherId = _teacherId;
    if (teacherId == null) return;
    context.read<LiveStreamingCubit>().loadMoreTeacherLiveSessions(teacherId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: TeacherPageHeader.height,
        titleSpacing: 0,
        leadingWidth: 60,
        leading: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: TeacherIconAction(
              icon: Icons.arrow_forward_rounded,
              tooltip: 'رجوع',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const TeacherPageHeader(
          title: 'البث المباشر',
          subtitle: 'حصص اللايف بتاعتك، وحضور كل حصة',
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: TeacherIconAction(
              icon: Icons.refresh_rounded,
              tooltip: 'تحديث',
              onPressed: _loadLives,
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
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
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: 4,
              itemBuilder: (_, __) => const LiveCardSkeleton(),
            );
          }

          if (state.liveSessions.isEmpty) {
            return _buildEmptyState();
          }

          final lives = state.liveSessions;
          // آخر عنصر في القايمة بيبقى مؤشر تحميل طالما فيه صفحة جاية
          final showLoader = state.hasMoreLives;

          return RefreshIndicator(
            onRefresh: () async {
              _loadLives();
              // بنستنى لحظة عشان المؤشر ما يختفيش قبل ما الصفحة توصل
              await Future<void>.delayed(const Duration(milliseconds: 500));
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: lives.length + (showLoader ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= lives.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: context.h(2)),
                    child: const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final live = lives[index];
                return _buildLiveCard(context, live);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateLiveDialog(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.video_call_rounded, color: Colors.white),
        label: const Text(
          'إنشاء Live',
          maxLines: 1,
          overflow: TextOverflow.visible,
          softWrap: false,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return TeacherEmptyState(
      icon: Icons.video_call_rounded,
      title: 'لا يوجد Live',
      subtitle: 'ابدأ أول بث مباشر لطلابك',
      action: TeacherButton(
        label: 'إنشاء Live',
        icon: Icons.video_call_rounded,
        expanded: false,
        onPressed: () => _showCreateLiveDialog(context),
      ),
    );
  }

  Widget _buildLiveCard(BuildContext context, LiveSessionModel live) {
    return TeacherLiveCard(
      live: live,
      onTap: () => _handleLiveTap(context, live),
      onLongPress: () => _showLiveActions(context, live),
      onStart: () => _startLive(context, live),
      onJoin: () => _joinLive(context, live),
      onEnd: () => _endLive(context, live),
      onAttendance: () => _viewAttendance(context, live),
    );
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
    ).then((_) {
      // القايمة مبقتش stream، فاللايف الجديد مش هيظهر لوحده: بنجيب أول صفحة
      // تاني بعد ما شيت الإنشاء يتقفل (10 قراءات مرة واحدة، مش مع كل بناء).
      if (mounted) _loadLives();
    });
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

    // الرسالة (نجاح أو خطأ) بتظهر من الـ listener اللي فوق، مش من هنا.
    await context.read<LiveStreamingCubit>().deleteLiveSession(live.id);
  }

  /// الضغط المطوّل بيفتح قايمة صغيرة: تعديل أو حذف — لصاحب الـ Live بس.
  Future<void> _showLiveActions(
    BuildContext context,
    LiveSessionModel live,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || live.teacherId != uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('التعديل والحذف لصاحب الـ Live بس')),
      );
      return;
    }

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          top: context.h(1.5),
          bottom: MediaQuery.of(sheetContext).padding.bottom + context.h(2),
          left: context.w(4),
          right: context.w(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            SizedBox(height: context.h(2)),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('تعديل الـ Live'),
              subtitle: const Text('العنوان، الوصف، وموعد البدء'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'حذف الـ Live',
                style: TextStyle(color: Colors.red),
              ),
              subtitle: const Text('بيتحذف نهائيًا مع سجلات الحضور'),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'edit') {
      await _showEditLiveSheet(context, live);
    } else if (action == 'delete') {
      await _confirmDeleteLive(context, live);
    }
  }

  /// تعديل بيانات اللايف. الطالب بيشوف الميعاد الجديد على طول لأن شاشته
  /// بتقرا نفس المستند من فايربيز.
  Future<void> _showEditLiveSheet(
    BuildContext context,
    LiveSessionModel live,
  ) async {
    final titleController = TextEditingController(text: live.title);
    final descriptionController =
        TextEditingController(text: live.description ?? '');
    DateTime? scheduledAt = live.scheduledAt;
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          Future<void> pickScheduledAt() async {
            final now = DateTime.now();
            final initial = scheduledAt ?? now.add(const Duration(hours: 1));
            final date = await showDatePicker(
              context: sheetContext,
              initialDate: initial.isBefore(now) ? now : initial,
              firstDate: DateTime(now.year - 1, now.month, now.day),
              lastDate: now.add(const Duration(days: 365)),
              builder: (pickerContext, child) => Theme(
                data: Theme.of(pickerContext).copyWith(
                  colorScheme: ColorScheme.light(primary: AppColors.primary),
                ),
                child: child!,
              ),
            );
            if (date == null) return;

            final time = await showTimePicker(
              context: sheetContext,
              initialTime: TimeOfDay.fromDateTime(initial),
              builder: (pickerContext, child) => Theme(
                data: Theme.of(pickerContext).copyWith(
                  colorScheme: ColorScheme.light(primary: AppColors.primary),
                ),
                child: child!,
              ),
            );
            if (time == null) return;

            setSheetState(() {
              scheduledAt = DateTime(
                date.year,
                date.month,
                date.day,
                time.hour,
                time.minute,
              );
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: context.w(4),
                vertical: context.h(2),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تعديل الـ Live',
                      style: TextStyle(
                        fontSize: context.sp(16),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: context.h(2)),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'العنوان',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: context.h(1.5)),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'الوصف',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: context.h(1.5)),
                    InkWell(
                      onTap: pickScheduledAt,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.w(3),
                          vertical: context.h(1.5),
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[400]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.schedule, color: AppColors.primary),
                            SizedBox(width: context.w(3)),
                            Expanded(
                              child: Text(
                                scheduledAt != null
                                    ? 'الموعد: ${_formatFullDate(scheduledAt!)}'
                                    : 'الموعد: مش محدد',
                                style: TextStyle(fontSize: context.sp(14)),
                              ),
                            ),
                            if (scheduledAt != null)
                              IconButton(
                                icon: const Icon(Icons.close, size: 20),
                                onPressed: () =>
                                    setSheetState(() => scheduledAt = null),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: context.h(2)),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                if (title.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text('اكتب عنوان الـ Live'),
                                    ),
                                  );
                                  return;
                                }
                                setSheetState(() => isSaving = true);
                                final description =
                                    descriptionController.text.trim();
                                // بنمسك الكيوبت والـnavigator قبل الـawait، عشان
                                // لو الشيت اتقفل في النص ما نستخدمش context ميت.
                                final cubit =
                                    context.read<LiveStreamingCubit>();
                                final navigator = Navigator.of(sheetContext);
                                await cubit.updateLiveSession(
                                  liveId: live.id,
                                  title: title,
                                  description: description,
                                  scheduledAt: scheduledAt,
                                  clearScheduledAt: scheduledAt == null,
                                );
                                if (!mounted) return;
                                if (navigator.mounted && navigator.canPop()) {
                                  navigator.pop();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            vertical: context.h(1.8),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('حفظ التعديل'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  String _formatFullDate(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'م' : 'ص';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} - '
        '$displayHour:$minute $period';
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
