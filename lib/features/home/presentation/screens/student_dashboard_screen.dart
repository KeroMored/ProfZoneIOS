// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ✅ For SystemNavigator
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Still needed for _loadParentPhone

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerSettingsCard;
import '../../../../shared/widgets/notifications/optimized_notification_bell.dart'; // ✅ Optimized notification bell
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../exams/presentation/cubit/exams_cubit.dart';
import '../../../exams/presentation/screens/student_exams_screen.dart';
import '../../../live_streaming/presentation/cubit/live_streaming_cubit.dart';
import '../../../live_streaming/presentation/screens/student_lives_screen.dart';
import '../../../notifications/presentation/screens/student_notifications_screen.dart';
import '../../../public_home/presentation/screens/public_home_screen.dart';
import '../../../students/presentation/screens/student_attendance_history_screen.dart';
import '../../../students/presentation/screens/student_settings_screen.dart';
import '../widgets/student/student_bottom_nav.dart';

class StudentDashboardScreen extends StatefulWidget {
  final String studentId;
  final String studentName;

  const StudentDashboardScreen({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _currentIndex = 0;
  UserModel? _currentUser;
  List<String> _studentGroupIds = []; // لتخزين مجموعات الطالب
  bool _hasLoadedExams = false; // Track if we've loaded exams for this session
  bool _hasLoadedLives = false; // Track if we've loaded lives for this session
  String? _parentPhone; // لتخزين رقم ولي الأمر
  LiveStreamingCubit? _liveStreamingCubit; // Store cubit reference

  @override
  void initState() {
    super.initState();
    _loadStudentGroups();
    _loadParentPhone();
    // Create LiveStreamingCubit but don't load data yet
    _liveStreamingCubit = getIt<LiveStreamingCubit>();
  }

  @override
  void dispose() {
    _liveStreamingCubit?.close();
    super.dispose();
  }

  Future<void> _loadParentPhone() async {
    try {
      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(widget.studentId)
          .get();

      if (studentDoc.exists && mounted) {
        final data = studentDoc.data();
        setState(() {
          _parentPhone = data?['parentPhone'] as String?;
        });
      }
    } catch (e) {
      print('⚠️ Error loading parent phone: $e');
    }
  }

  Future<void> _loadStudentGroups() async {
    try {
      print('🔍 Loading groups for student: ${widget.studentId}');
      
      // ✅ FIX: Get groups from teacher_student_links, not from groups collection
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: widget.studentId)
          .get();

      print('📊 Found ${linksSnapshot.docs.length} teacher-student links');

      if (mounted) {
        // Extract unique groupIds from links
        final groupIds = linksSnapshot.docs
            .map((doc) => doc.data()['groupId'] as String?)
            .where((groupId) => groupId != null && groupId.isNotEmpty)
            .cast<String>()
            .toSet() // Use Set to remove duplicates
            .toList();

        setState(() {
          _studentGroupIds = groupIds;
        });
        
        // Debug: Print group IDs
        print('🎓 Student ${widget.studentId} is in ${_studentGroupIds.length} groups:');
        for (var doc in linksSnapshot.docs) {
          final data = doc.data();
          final groupId = data['groupId'] as String?;
          final groupName = data['groupName'] as String? ?? 'Unknown';
          final teacherId = data['teacherId'] as String? ?? 'Unknown';
          print('  - Group: $groupName (ID: $groupId, Teacher: $teacherId)');
        }

        // ✅ FIX: If user is already on exams tab, load exams now
        if (_currentIndex == 1 && !_hasLoadedExams && _studentGroupIds.isNotEmpty) {
          _hasLoadedExams = true;
          print('🔄 Groups loaded while on exams tab - loading exams now...');
          print('📊 Student ID: ${widget.studentId}');
          print('📊 Group IDs: $_studentGroupIds');
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              try {
                context.read<ExamsCubit>().loadStudentExams(
                      studentId: widget.studentId,
                      groupIds: _studentGroupIds,
                    );
              } catch (e) {
                print('❌ Error calling loadStudentExams: $e');
              }
            }
          });
        }
      }
    } catch (e) {
      print('❌ Error loading student groups: $e');
      if (mounted) {
        setState(() {
          _studentGroupIds = [];
        });
      }
    }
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
          BlocProvider(
            create: (context) => getIt<AuthCubit>()..checkAuthStatus(),
          ),
          BlocProvider(
            create: (context) => getIt<ExamsCubit>(),
          ),
        ],
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            // Update _currentUser when auth state changes
            if (authState is AuthAuthenticated && _currentUser?.id != authState.user.id) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    _currentUser = authState.user;
                  });
                }
              });
            }
            
            return Scaffold(
            backgroundColor: AppColors.background,
            appBar: _currentIndex == 4 // Settings
                ? AppBar(
                    backgroundColor: AppColors.surface,
                    elevation: 0,
                    toolbarHeight: context.isMobile ? context.h(7) : context.h(6),
                    title: Text(
                      'الإعدادات',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: context.isMobile ? context.f(5) : context.f(4.5),
                      ),
                    ),
                  )
                : _currentIndex == 3 // Attendance
                    ? AppBar(
                        backgroundColor: AppColors.surface,
                        elevation: 0,
                        toolbarHeight: context.isMobile ? context.h(7) : context.h(6),
                        title: Text(
                          'سجل الحضور',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            fontSize: context.isMobile ? context.f(5) : context.f(4.5),
                          ),
                        ),
                        actions: [
                          IconButton(
                            icon: Icon(
                              Icons.qr_code_2,
                              color: AppColors.primary,
                              size: context.isMobile ? context.icon(6) : context.icon(5),
                            ),
                            onPressed: () => _showQRCodeDialog(context),
                          ),
                          // 🔔 Notifications Bell Icon
                          _buildNotificationBell(context),
                        ],
                      )
                    : null, // Hide app bar for PublicHomeScreen (it has its own)
            body: IndexedStack(
              index: _currentIndex,
              children: [
                // Home Tab - PublicHomeScreen with ads and teachers
                const PublicHomeScreen(),

                // Exams Tab
                BlocProvider.value(
                  value: context.read<ExamsCubit>(),
                  child: StudentExamsScreen(
                    studentId: widget.studentId,
                    studentName: widget.studentName,
                    studentGroupIds: _studentGroupIds,
                  ),
                ),

                // Live Tab (new)
                BlocProvider.value(
                  value: _liveStreamingCubit!,
                  child: const StudentLivesScreen(),
                ),

                // Attendance History Tab (index 3 now)
                StudentAttendanceHistoryScreen(
                  studentId: widget.studentId,
                  studentName: widget.studentName,
                  parentPhone: _parentPhone,
                ),

                // Settings Tab (index 4 now)
                _currentUser != null
                    ? StudentSettingsScreen(user: _currentUser!)
                    : Padding(
                        padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
                        child: Column(
                          children: List.generate(
                            4,
                            (index) => Padding(
                              padding: EdgeInsets.only(bottom: context.h(1.5)),
                              child: ShimmerSettingsCard(),
                            ),
                          ),
                        ),
                      ),
              ],
            ),

            bottomNavigationBar: StudentBottomNav(
              currentIndex: _currentIndex,
              onTap: (index) {
                print('🎯 ========== Student Bottom Nav Tapped ==========');
                print('📊 Tapped index: $index');
                print('📊 Current index: $_currentIndex');
                print('📊 Student ID: ${widget.studentId}');
                print('📊 Student Groups: $_studentGroupIds (${_studentGroupIds.length} groups)');
                
                setState(() {
                  _currentIndex = index;
                });
                
                // Tab names for debugging
                final tabNames = ['الرئيسية', 'الامتحانات', 'Live', 'الحضور', 'الإعدادات'];
                print('✅ Navigated to tab: ${tabNames[index]}');
                
                // ✅ Load exams ONLY when user navigates to exams tab (index 1)
                if (index == 1 && !_hasLoadedExams) {
                  if (_studentGroupIds.isNotEmpty) {
                    _hasLoadedExams = true;
                    print('🔄 User navigated to exams tab - loading exams...');
                    print('📊 Student ID: ${widget.studentId}');
                    print('📊 Group IDs: $_studentGroupIds');
                    // Trigger exam load
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        try {
                          context.read<ExamsCubit>().loadStudentExams(
                                studentId: widget.studentId,
                                groupIds: _studentGroupIds,
                              );
                        } catch (e) {
                          print('❌ Error calling loadStudentExams: $e');
                        }
                      }
                    });
                  } else {
                    print('⏳ User on exams tab but groups not loaded yet - will load when groups are ready');
                  }
                }
                
                // ✅ Load lives ONLY when user navigates to live tab (index 2)
                if (index == 2 && !_hasLoadedLives) {
                  _hasLoadedLives = true;
                  print('🔄 User navigated to live tab - loading lives...');
                  // Trigger live load
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _liveStreamingCubit != null) {
                      _liveStreamingCubit!.loadStudentLiveSessions(widget.studentId);
                    }
                  });
                }
                
                print('========================================');
              },
            ),
          );
        },
        ),
      ),
    );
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

  void _showQRCodeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'رمز QR الخاص بك',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.isMobile ? context.f(4.5) : context.f(4),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(context.w(4)),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(context.w(3)),
                border: Border.all(color: Colors.grey[300]!, width: context.w(0.5)),
              ),
              child: _currentUser?.studentCode != null
                  ? QrImageView(
                      data: _currentUser!.studentCode!,
                      version: QrVersions.auto,
                      size: context.w(50),
                      backgroundColor: Colors.white,
                      errorCorrectionLevel: QrErrorCorrectLevel.H,
                    )
                  : Icon(
                      Icons.qr_code_2,
                      size: context.w(50),
                      color: Colors.grey,
                    ),
            ),
            SizedBox(height: context.h(2)),
            if (_currentUser?.studentCode != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(4), vertical: context.h(1)),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(context.w(2)),
                ),
                child: Text(
                  _currentUser!.studentCode!,
                  style: TextStyle(
                    fontSize: context.f(5),
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 2,
                  ),
                ),
              ),
            SizedBox(height: context.h(1.5)),
            Text(
              'استخدم هذا الرمز لتسجيل الحضور',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.f(3.25),
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'إغلاق',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(4) : context.f(3.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 🔔 Build notification bell icon with badge (Optimized with polling)
  Widget _buildNotificationBell(BuildContext context) {
    return OptimizedNotificationBell(
      userId: widget.studentId,
      userName: widget.studentName,
      userRole: UserRole.student,
      iconSize: context.isMobile ? context.icon(6) : context.icon(5),
      onPressed: () {
        print('🔔 Notification bell pressed for student: ${widget.studentId}');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudentNotificationsScreen(
              studentId: widget.studentId,
            ),
          ),
        ).then((_) {
          print('✅ Returned from notifications screen');
        });
      },
    );
  }
}
