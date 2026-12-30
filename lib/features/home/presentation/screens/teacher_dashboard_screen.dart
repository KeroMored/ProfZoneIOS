// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ✅ For SystemNavigator
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../groups/presentation/cubit/groups_cubit.dart';
import '../../../groups/presentation/cubit/groups_state.dart';
import '../../../groups/presentation/screens/create_group_screen.dart';
import '../../../groups/presentation/widgets/group_card.dart';
import '../../../groups/presentation/widgets/today_session_card.dart';
import '../../../groups/presentation/screens/group_detail_screen.dart';
import '../../../attendance/presentation/screens/offline_attendance_scanner_screen.dart';
import '../../../attendance/presentation/cubit/attendance_cubit.dart';
import '../../../attendance/presentation/cubit/attendance_state.dart';
import '../../../attendance/presentation/widgets/sync_badge_widget.dart';
import '../../../attendance/presentation/widgets/sync_progress_dialog.dart';
import '../../../students/presentation/screens/teacher_students_screen.dart';
import '../../../students/presentation/screens/add_student_method_selection_screen.dart';
import '../../../students/presentation/screens/archived_students_screen.dart';
import '../../../playlists/presentation/screens/teacher_playlists_screen.dart';
import '../../../playlists/presentation/screens/teacher_subscriptions_screen.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../settings/presentation/cubit/settings_state.dart';
import '../../../notifications/presentation/screens/teacher_notifications_screen.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ShimmerGroupCard;
import '../../../../shared/widgets/states/premium_empty_state.dart';
import '../widgets/teacher/teacher_bottom_nav.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../../../groups/presentation/screens/archived_groups_screen.dart';

class TeacherDashboardScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherDashboardScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  int _currentIndex = 0;
  late final GroupsCubit _groupsCubit;
  late final AttendanceCubit _attendanceCubit;
  late final AuthCubit _authCubit;
  final ScrollController _scrollController = ScrollController();
  bool _isSyncDialogShowing = false;
  int _syncTotalSessions = 0;
  UserModel? _currentUser;

  @override
  void initState() {
    super.initState();
    _groupsCubit = GroupsCubit(repository: getIt());
    _attendanceCubit = getIt<AttendanceCubit>();
    _authCubit = getIt<AuthCubit>();
    _attendanceCubit.loadUnsyncedCount();
    _scrollController.addListener(_onScroll);
    _loadCurrentTabData();
    _authCubit.checkAuthStatus();
  }

  @override
  void dispose() {
    _groupsCubit.close();
    _attendanceCubit.close();
    // ❌ DON'T close AuthCubit - it's a singleton shared across the app!
    // _authCubit.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _groupsCubit.loadMoreGroups();
    }
  }

  void _loadCurrentTabData() {
    switch (_currentIndex) {
      case 0: // Home - Today's groups
        _loadTodayGroups();
        break;
      case 1: // All Groups
        _groupsCubit.loadGroups(
          teacherId: widget.teacherId,
          status: GroupStatus.active,
        );
        break;
      case 2: // Students
        // TODO: Load students
        break;
      case 3: // Exams
        // TODO: Load exams
        break;
      case 4: // Settings
        // Load current user for settings
        break;
    }
  }

  void _loadTodayGroups() {
    // تحميل حصص اليوم (Offline-First)
    _groupsCubit.loadTodayGroups(
      teacherId: widget.teacherId,
    );
  }

  void _onNavTap(int index) {
    if (index == _currentIndex) return;

    setState(() {
      _currentIndex = index;
    });

    _loadCurrentTabData();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldPop = await _showExitConfirmationDialog(context);
        if (shouldPop == true) {
          // ✅ Exit the app properly
          SystemNavigator.pop();
        }
      },
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _groupsCubit),
          BlocProvider.value(value: _attendanceCubit),
          BlocProvider.value(value: _authCubit),
        ],
        child: MultiBlocListener(
          listeners: [
            // Listen to AuthCubit for user data
            BlocListener<AuthCubit, AuthState>(
              bloc: _authCubit,
              listener: (context, state) {
                print(
                    '🔐 Teacher Dashboard - Auth State: ${state.runtimeType}');
                if (state is AuthAuthenticated) {
                  setState(() {
                    _currentUser = state.user;
                  });
                }
              },
            ),
            // Listen to AttendanceCubit for sync status
            BlocListener<AttendanceCubit, AttendanceState>(
              listener: (context, state) {
                print('📡 Dashboard State: ${state.runtimeType}');

                if (state is SyncInProgress) {
                  // Show progress dialog when sync starts
                  if (!_isSyncDialogShowing) {
                    _isSyncDialogShowing = true;
                    print(
                        '📊 Showing progress dialog: ${state.progress}% | Total: $_syncTotalSessions');

                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (dialogContext) =>
                          BlocBuilder<AttendanceCubit, AttendanceState>(
                        bloc: _attendanceCubit,
                        builder: (context, state) {
                          int current = 0;
                          int total = _syncTotalSessions;

                          if (state is SyncInProgress) {
                            if (total > 0) {
                              current =
                                  ((state.progress / 100) * total).round();
                            }
                          }

                          return SyncProgressDialog(
                            currentSession: current,
                            totalSessions: total,
                          );
                        },
                      ),
                    );
                  }
                } else if (state is BulkSyncCompleted) {
                  print(
                      '✅ Sync completed: ${state.result.successCount}/${state.result.totalSessions}');

                  // Close progress dialog if shown
                  if (_isSyncDialogShowing) {
                    _isSyncDialogShowing = false;
                    // ✅ Check if widget is still mounted before popping
                    if (mounted && Navigator.canPop(context)) {
                      Navigator.of(context).pop();
                    }
                  }

                  // ✅ Show result dialog only if mounted
                  if (mounted) {
                    SyncProgressDialog.showResult(context, state.result);
                  }

                  // Reload unsynced count
                  _attendanceCubit.loadUnsyncedCount();
                } else if (state is SyncFailed) {
                  print('❌ Sync failed: ${state.message}');

                  // Close progress dialog if shown
                  if (_isSyncDialogShowing) {
                    _isSyncDialogShowing = false;
                    // ✅ Check if widget is still mounted before popping
                    if (mounted && Navigator.canPop(context)) {
                      Navigator.of(context).pop();
                    }
                  }

                  // ✅ Show error message only if mounted
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                } else if (state is AttendanceError) {
                  print('⚠️ Attendance error: ${state.message}');

                  // Close progress dialog if shown (in case error happens during sync)
                  if (_isSyncDialogShowing) {
                    _isSyncDialogShowing = false;
                    // ✅ Safe navigation pop with mounted check
                    if (mounted && Navigator.canPop(context)) {
                      try {
                        Navigator.of(context).pop();
                      } catch (e) {
                        print('⚠️ Error popping navigator: $e');
                      }
                    }
                  }

                  // ✅ Handle error messages only if mounted
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: state.message.contains('لا توجد حصص')
                            ? Colors.blue
                            : Colors.red,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                } else if (state is OfflineMode) {
                  // Store the total sessions count for progress dialog
                  _syncTotalSessions = state.unsyncedCount;
                  print('💾 Unsynced sessions count: $_syncTotalSessions');
                } else if (state is SessionActive) {
                  _syncTotalSessions = state.unsyncedCount;
                } else if (state is SessionsLoaded) {
                  _syncTotalSessions = state.unsyncedCount;
                }
              },
            ),
          ],
          child: Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              title: Text(
                _getAppBarTitle(),
                style: TextStyle(
                    fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
              ),
              toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
              elevation: 0,
              actions: [
                if (_currentIndex ==
                    0) // Today's sessions tab - show sync badge
                  SyncBadgeWidget(
                    onPressed: () => _attendanceCubit.bulkSyncSessions(),
                  ),
                if (_currentIndex == 1) ...[
                  // Groups tab - show archive button
                  IconButton(
                    icon: Icon(Icons.archive,
                        size: context.isMobile
                            ? context.icon(6)
                            : context.icon(5)),
                    tooltip: 'المجموعات المؤرشفة',
                    onPressed: _navigateToArchivedGroups,
                  ),
                  IconButton(
                    icon: Icon(Icons.add,
                        size: context.isMobile
                            ? context.icon(6)
                            : context.icon(5)),
                    onPressed: () => _showCreateGroupDialog(context),
                  ),
                ],
                if (_currentIndex == 2) // Students tab - show archived students
                  IconButton(
                    icon: Icon(Icons.archive,
                        size: context.isMobile
                            ? context.icon(6)
                            : context.icon(5)),
                    tooltip: 'الطلاب المؤرشفون',
                    onPressed: _navigateToArchivedStudents,
                  ),
              ],
            ),
            body: _buildBody(),
            floatingActionButton: _buildFAB(),
            bottomNavigationBar: TeacherBottomNav(
              currentIndex: _currentIndex,
              onTap: _onNavTap,
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildFAB() {
    if (_currentIndex == 2) {
      // Students tab - show add student FAB
      return FloatingActionButton.extended(
        onPressed: _showAddStudentMethodDialog,
        icon: Icon(Icons.add,
            size: context.isMobile ? context.icon(5) : context.icon(4.5)),
        label: Text(
          'إضافة طالب',
          style: TextStyle(
            fontSize: context.isMobile ? context.f(4) : context.f(3.5),
          ),
        ),
      );
    }
    return null;
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'حصص اليوم';
      case 1:
        return 'المجموعات';
      case 2:
        return 'الطلاب';
      case 3:
        return 'الامتحانات';
      case 4:
        return 'المزيد';
      default:
        return 'مرحباً ${widget.teacherName}';
    }
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildTodayGroupsTab();
      case 1:
        return _buildAllGroupsTab();
      case 2:
        return _buildStudentsTab();
      case 3:
        return _buildExamsTab();
      case 4:
        return _buildSettingsTab();
      default:
        return const SizedBox();
    }
  }

  // Tab 0: Today's Groups
  Widget _buildTodayGroupsTab() {
    return BlocBuilder<GroupsCubit, GroupsState>(
      builder: (context, state) {
        if (state is GroupsLoading) {
          return ListView.builder(
            padding:
                EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
            itemCount: 4,
            itemBuilder: (_, __) => const TodaySessionCardSkeleton(),
          );
        }

        if (state is GroupsError) {
          // Show retry option instead of error message
          return TeacherEmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'تعذر تحميل حصص اليوم',
            subtitle: state.message,
            tone: TeacherTone.danger,
            action: TeacherButton(
              label: 'إعادة المحاولة',
              icon: Icons.refresh_rounded,
              expanded: false,
              onPressed: _loadTodayGroups,
            ),
          );
        }

        if (state is GroupsLoaded) {
          // loadTodayGroups() already returns today's groups only
          final todayGroups = state.groups;

          if (todayGroups.isEmpty) {
            return const TeacherEmptyState(
              icon: Icons.event_available_rounded,
              title: 'لا توجد حصص اليوم',
              subtitle: 'مفيش مجموعات مقررة عليك النهاردة',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _loadTodayGroups(),
            child: ListView.builder(
              padding: EdgeInsets.all(
                  context.isMobile ? context.w(4) : context.w(3)),
              itemCount: todayGroups.length,
              itemBuilder: (context, index) {
                // Alternate animation direction: even from right, odd from left
                return _AnimatedSlideCard(
                  index: index,
                  fromLeft: index.isOdd,
                  child: TodaySessionCard(
                    group: todayGroups[index],
                    onTap: () => _openAttendanceScanner(todayGroups[index]),
                  ),
                );
              },
            ),
          );
        }

        return const SizedBox();
      },
    );
  }

  // Tab 1: All Groups with Pagination
  Widget _buildAllGroupsTab() {
    return BlocBuilder<GroupsCubit, GroupsState>(
      builder: (context, state) {
        // المجموعات اللي على الشاشة دلوقتي: المعروضة، أو اللي كانت معروضة
        // قبل تحديث جاري. مش بنمسحها عشان الصفحة ماتبانش فاضية في النص.
        final groups = state is GroupsLoaded
            ? state.groups
            : state is GroupsLoadingMore
                ? state.currentGroups
                : state is GroupsLoading
                    ? state.previousGroups
                    : const <GroupModel>[];

        final isLoadingMore = state is GroupsLoadingMore;
        final isRefreshing = state is GroupsLoading;

        // لسه مفيش أي نتيجة وصلت (أول تحميل): skeleton، ومش شاشة
        // "إنشاء مجموعة" اللي بتخلي المدرس يفتكر إن مجموعاته اتمسحت.
        if (groups.isEmpty &&
            (state is GroupsInitial || state is GroupsLoading)) {
          return _buildGroupsSkeleton(context);
        }

        if (groups.isEmpty && state is GroupsError) {
          return PremiumEmptyState(
            icon: Icons.refresh,
            title: 'تعذر تحميل المجموعات',
            subtitle: state.message,
            actionLabel: 'إعادة المحاولة',
            onAction: () {
              _groupsCubit.loadGroups(
                teacherId: widget.teacherId,
                status: GroupStatus.active,
              );
            },
          );
        }

        // فاضي فعلاً: النتيجة وصلت من السيرفر وطلعت صفر.
        if (groups.isEmpty) {
          return PremiumEmptyState(
            icon: Icons.group_add,
            title: 'لا توجد مجموعات',
            subtitle: 'ابدأ بإنشاء مجموعة جديدة',
            actionLabel: 'إنشاء مجموعة',
            onAction: () => _showCreateGroupDialog(context),
          );
        }

        return Column(
          children: [
            // شريط رفيع لما بنحدّث والقايمة القديمة لسه معروضة
            if (isRefreshing) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await _groupsCubit.loadGroups(
                    teacherId: widget.teacherId,
                    status: GroupStatus.active,
                  );
                },
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.all(
                      context.isMobile ? context.w(4) : context.w(3)),
                  itemCount: groups.length + (isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == groups.length) {
                      return Center(
                        child: Padding(
                          padding: EdgeInsets.all(
                              context.isMobile ? context.w(4) : context.w(3)),
                          child: Column(
                            children: [
                              ShimmerGroupCard(),
                              SizedBox(height: context.h(2)),
                              ShimmerGroupCard(),
                              SizedBox(height: context.h(2)),
                              ShimmerGroupCard(),
                            ],
                          ),
                        ),
                      );
                    }

                    return Padding(
                      padding: EdgeInsets.only(bottom: context.h(1.5)),
                      child: GroupCard(
                        group: groups[index],
                        onTap: () => _openGroupDetail(groups[index]),
                        onEdit: () =>
                            _showEditGroupDialog(context, groups[index]),
                        onDelete: () =>
                            _showDeleteConfirmation(context, groups[index]),
                        onArchive: () =>
                            _handleArchiveToggle(context, groups[index]),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// skeleton لحد ما أول نتيجة توصل.
  Widget _buildGroupsSkeleton(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
      itemCount: 6,
      itemBuilder: (_, __) => ShimmerGroupCard(),
    );
  }

  // Tab 2: Students (Coming Soon)
  Widget _buildStudentsTab() {
    return TeacherStudentsScreen(teacherId: widget.teacherId);
  }

  // Tab 3: Exams
  Widget _buildExamsTab() {
    // Navigate to exams list screen
    return Container(
      padding: EdgeInsets.all(context.w(4)),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_rounded,
              size: context.icon(20),
              color: const Color(0xFF4ECDC4),
            ),
            SizedBox(height: context.h(2)),
            Text(
              'الامتحانات',
              style: TextStyle(
                fontSize: context.f(5),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.h(1)),
            Text(
              'قم بإنشاء وإدارة امتحاناتك',
              style: TextStyle(
                fontSize: context.f(4),
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.h(3)),
            ElevatedButton.icon(
              onPressed: () {
                context.push(
                  '/exams-list',
                  extra: {
                    'teacherId': widget.teacherId,
                    'teacherName': widget.teacherName,
                  },
                );
              },
              icon: const Icon(Icons.arrow_forward),
              label: const Text('الذهاب إلى الامتحانات'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4ECDC4),
                padding: EdgeInsets.symmetric(
                  horizontal: context.w(6),
                  vertical: context.h(1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tab 4: Settings
  Widget _buildSettingsTab() {
    // Use the user data that was passed when navigating to dashboard
    // Or get it directly from route
    final user = _currentUser ??
        UserModel(
          id: widget.teacherId,
          email: 'teacher@example.com', // Will be updated from AuthCubit
          name: widget.teacherName,
          role: UserRole.teacher,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

    return _buildSettingsContent(user);
  }

  Widget _buildSettingsContent(UserModel user) {
    final cubit = getIt<SettingsCubit>();

    return BlocProvider.value(
      value: cubit,
      child: BlocConsumer<SettingsCubit, SettingsState>(
        listener: (context, state) {
          if (state is SettingsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is SettingsUpdated) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم تحديث الإعدادات بنجاح'),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is LoggedOut) {
            // Navigate to login after logout
            context.go('/login');
          }
        },
        builder: (context, state) {
          if (state is SettingsLoading) {
            return Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }

          return SingleChildScrollView(
            padding:
                EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
            child: _buildSettingsBody(user, cubit),
          );
        },
      ),
    );
  }

  Widget _buildSettingsBody(UserModel user, SettingsCubit cubit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Welcome Card
        _buildWelcomeCard(user),
        SizedBox(height: context.h(2.5)),

        // Quick Actions
        _buildQuickActionsSection(),
        SizedBox(height: context.h(2.5)),

        // Logout Button
        _buildSettingsLogoutButton(cubit),
        SizedBox(height: context.h(3)),
      ],
    );
  }

  Widget _buildWelcomeCard(UserModel user) {
    final avatarSize = context.isMobile ? context.w(15) : context.w(12);

    return Container(
      padding: EdgeInsets.all(context.isMobile ? context.w(5) : context.w(4)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue,
            Colors.blue.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
            context.isMobile ? context.w(4) : context.w(3)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: context.isMobile ? 12 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                user.name[0].toUpperCase(),
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(6) : context.f(5),
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),
          ),
          SizedBox(width: context.isMobile ? context.w(4) : context.w(3)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مرحباً',
                  style: TextStyle(
                    fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                    color: Colors.white70,
                  ),
                ),
                SizedBox(height: context.h(0.5)),
                Text(
                  user.name,
                  style: TextStyle(
                    fontSize: context.isMobile ? context.f(5) : context.f(4.5),
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: context.h(0.5)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal:
                        context.isMobile ? context.w(2.5) : context.w(2),
                    vertical: context.h(0.5),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(
                        context.isMobile ? context.w(2) : context.w(1.5)),
                  ),
                  child: Text(
                    'مدرس',
                    style: TextStyle(
                      fontSize:
                          context.isMobile ? context.f(3) : context.f(2.5),
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.w(1)),
          child: Text(
            'الإجراءات السريعة',
            style: TextStyle(
              fontSize: context.isMobile ? context.f(4.5) : context.f(4),
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        SizedBox(height: context.h(1.5)),
        // Row 1
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.notifications_active,
                title: 'الإشعارات',
                color: const Color(0xFFFF6B6B),
                onTap: () {
                  // Navigate to teacher notifications screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TeacherNotificationsScreen(
                        teacherId: widget.teacherId,
                        teacherName: widget.teacherName,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(width: context.w(3)),
            Expanded(
              child: _buildActionCard(
                icon: Icons.video_call,
                title: 'Lives',
                color: const Color(0xFF9B59B6),
                onTap: () {
                  context.push('/teacher-lives');
                },
              ),
            ),
          ],
        ),
        SizedBox(height: context.h(1.5)),
        // Row 2
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.video_library,
                title: 'الفيديوهات',
                color: const Color(0xFF9b59b6),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          TeacherPlaylistsScreen(teacherId: widget.teacherId),
                    ),
                  );
                },
              ),
            ),
            SizedBox(width: context.w(3)),
            Expanded(
              child: _buildActionCard(
                icon: Icons.subscriptions,
                title: 'اشتراكات الفيديوهات',
                color: const Color(0xFFf39c12),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TeacherSubscriptionsScreen(
                        teacherId: widget.teacherId,
                        teacherName: widget.teacherName,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        SizedBox(height: context.h(1.5)),
        // Row 3
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.home,
                title: 'الصفحة الرئيسية',
                color: const Color(0xFF3498db),
                onTap: () => context.go('/home'),
              ),
            ),
            SizedBox(width: context.w(3)),
            Expanded(child: SizedBox()), // Empty placeholder for alignment
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    final iconSize = context.isMobile ? context.icon(8) : context.icon(6.5);

    return InkWell(
      onTap: onTap,
      borderRadius:
          BorderRadius.circular(context.isMobile ? context.w(4) : context.w(3)),
      child: Container(
        padding: EdgeInsets.all(context.isMobile ? context.w(5) : context.w(4)),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(
              context.isMobile ? context.w(4) : context.w(3)),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(
                  context.isMobile ? context.w(3) : context.w(2.5)),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: iconSize,
                color: color,
              ),
            ),
            SizedBox(height: context.h(1.5)),
            Text(
              title,
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsLogoutButton(SettingsCubit cubit) {
    return ElevatedButton.icon(
      onPressed: () => _showSettingsLogoutDialog(cubit),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red[50],
        foregroundColor: Colors.red[700],
        minimumSize: Size(
            double.infinity, context.isMobile ? context.h(7) : context.h(6)),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
              context.isMobile ? context.w(3) : context.w(2.5)),
          side: BorderSide(color: Colors.red[300]!),
        ),
      ),
      icon: Icon(Icons.logout,
          size: context.isMobile ? context.icon(5) : context.icon(4.5)),
      label: Text(
        'تسجيل الخروج',
        style: TextStyle(
          fontSize: context.isMobile ? context.f(4) : context.f(3.5),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSettingsSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(left: context.w(1), bottom: context.h(1)),
      child: Text(
        title,
        style: TextStyle(
          fontSize: context.isMobile ? context.f(3.5) : context.f(3),
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: EdgeInsets.only(bottom: context.h(1)),
      elevation: 1,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
              context.isMobile ? context.w(3) : context.w(2.5))),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding:
              EdgeInsets.all(context.isMobile ? context.w(2) : context.w(1.5)),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(
                context.isMobile ? context.w(2) : context.w(1.5)),
          ),
          child: Icon(
            icon,
            color: Colors.blue,
            size: context.isMobile ? context.icon(6) : context.icon(5),
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: context.isMobile ? context.f(4) : context.f(3.5),
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(3) : context.f(2.5),
                  color: Colors.grey[600],
                ),
              )
            : null,
        trailing: Icon(
          Icons.chevron_right,
          color: Colors.grey[400],
          size: context.isMobile ? context.icon(5) : context.icon(4.5),
        ),
      ),
    );
  }

  void _showSettingsLogoutDialog(SettingsCubit cubit) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              // Show loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (ctx) => Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
              );

              // Perform actual logout using AuthCubit
              await _authCubit.signOut();

              // Close loading
              if (mounted) {
                Navigator.pop(context);
                // Navigate to login
                context.go('/login');
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _groupsCubit,
          child: CreateGroupScreen(teacherId: widget.teacherId),
        ),
      ),
    );

    // Refresh if group was created
    if (result == true) {
      _groupsCubit.refresh();
    }
  }

  void _showEditGroupDialog(BuildContext context, GroupModel group) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _groupsCubit,
          child: CreateGroupScreen(
            teacherId: widget.teacherId,
            group: group,
          ),
        ),
      ),
    );

    // Refresh if group was updated
    if (result == true) {
      _groupsCubit.refresh();
    }
  }

  void _showDeleteConfirmation(BuildContext context, GroupModel group) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف المجموعة'),
        content: Text(
          'هل أنت متأكد من حذف "${group.name}"?\n\n'
          'لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _groupsCubit.deleteGroup(group.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _handleArchiveToggle(BuildContext context, GroupModel group) {
    if (group.isArchived) {
      _groupsCubit.unarchiveGroup(group.id);
    } else {
      _groupsCubit.archiveGroup(group.id);
    }
  }

  void _openAttendanceScanner(GroupModel group) {
    // فتح Scanner مباشرة بدون Alert Dialog
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OfflineAttendanceScannerScreen(
          groupId: group.id,
          groupName: group.name,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  void _openGroupDetail(GroupModel group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GroupDetailScreen(
          group: group,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  void _showAddStudentMethodDialog() {
    // فتح صفحة كاملة بدل Dialog
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddStudentMethodSelectionScreen(
          teacherId: widget.teacherId,
        ),
      ),
    ).then((result) {
      if (result != null) {
        // Refresh will happen automatically via StreamBuilder
      }
    });
  }

  void _navigateToArchivedStudents() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArchivedStudentsScreen(
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  void _navigateToArchivedGroups() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArchivedGroupsScreen(
          teacherId: widget.teacherId,
        ),
      ),
    ).then((_) {
      // Refresh groups list when coming back from archived groups
      if (_currentIndex == 1) {
        _groupsCubit.loadGroups(
          teacherId: widget.teacherId,
          status: GroupStatus.active,
        );
      }
    });
  }

  Future<bool?> _showExitConfirmationDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'تأكيد الخروج',
          textAlign: TextAlign.right,
        ),
        content: const Text(
          'هل تريد الخروج من التطبيق؟',
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
  }
}

/// Animated Slide Card Widget
/// Cards slide in alternately from left and right with staggered delay
class _AnimatedSlideCard extends StatefulWidget {
  final int index;
  final bool fromLeft;
  final Widget child;

  const _AnimatedSlideCard({
    required this.index,
    required this.fromLeft,
    required this.child,
  });

  @override
  State<_AnimatedSlideCard> createState() => _AnimatedSlideCardState();
}

class _AnimatedSlideCardState extends State<_AnimatedSlideCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Create animation controller with staggered delay based on index
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    // Slide animation - from left or right based on index
    _slideAnimation = Tween<Offset>(
      begin: widget.fromLeft ? const Offset(-1.0, 0.0) : const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    // Fade animation
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeIn,
      ),
    );

    // Start animation with staggered delay
    Future.delayed(
      Duration(milliseconds: widget.index * 100), // 100ms delay per card
      () {
        if (mounted) {
          _controller.forward();
        }
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}
