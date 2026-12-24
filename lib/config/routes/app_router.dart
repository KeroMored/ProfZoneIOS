// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection.dart';
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/attendance/presentation/screens/active_session_screen.dart';
import '../../features/attendance/presentation/screens/attendance_qr_scanner_screen.dart';
import '../../features/attendance/presentation/screens/attendance_sessions_screen.dart';
import '../../features/auth/data/models/user_model.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/presentation/screens/teacher_login_screen.dart';
import '../../features/auth/presentation/screens/qr_scanner_screen.dart';
import '../../features/auth/presentation/screens/student_code_login_screen.dart';
import '../../features/auth/presentation/screens/student_qr_display_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/exams/presentation/cubit/exams_cubit.dart';
import '../../features/exams/presentation/screens/create_exam_screen.dart';
import '../../features/exams/presentation/screens/exams_list_screen.dart';
import '../../features/exams/presentation/screens/question_form_screen.dart';
import '../../features/exams/presentation/screens/take_exam_screen.dart';
import '../../features/exams/presentation/screens/exam_result_screen.dart';
import '../../features/exams/presentation/screens/add_edit_question_screen.dart';
import '../../features/exams/presentation/screens/edit_exam_info_screen.dart';
import '../../features/exams/presentation/screens/exam_detail_screen.dart';
import '../../features/exams/data/models/exam_question_model.dart';
import '../../features/exams/data/models/exam_model.dart';
import '../../features/exams/data/models/exam_submission_model.dart';
import '../../features/groups/presentation/cubit/groups_cubit.dart';
import '../../features/groups/presentation/screens/group_detail_screen.dart';
import '../../features/groups/presentation/screens/groups_list_screen.dart';
import '../../features/groups/data/models/group_model.dart';
import '../../features/home/presentation/screens/student_dashboard_screen.dart';
import '../../features/home/presentation/screens/teacher_dashboard_screen.dart';
import '../../features/payments/presentation/screens/payment_dashboard_screen.dart';
import '../../features/payments/presentation/screens/payment_types_screen.dart';
import '../../features/payments/presentation/screens/payments_list_screen.dart';
import '../../features/payments/presentation/screens/student_ledger_screen.dart';
import '../../features/reports/presentation/screens/attendance_report_screen.dart';
import '../../features/reports/presentation/screens/groups_report_screen.dart';
import '../../features/reports/presentation/screens/homework_report_screen.dart';
import '../../features/reports/presentation/screens/payment_report_screen.dart';
import '../../features/reports/presentation/screens/reports_dashboard_screen.dart';
import '../../features/reports/presentation/screens/reports_history_screen.dart';
import '../../features/reports/presentation/screens/students_report_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/device_management_screen.dart';
import '../../features/settings/presentation/screens/notification_settings_screen.dart';
import '../../features/settings/presentation/screens/privacy_policy_screen.dart';
import '../../features/settings/presentation/screens/profile_screen.dart';
import '../../features/settings/presentation/screens/qr_regeneration_screen.dart';
import '../../features/settings/presentation/screens/security_settings_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/support_screen.dart';
import '../../features/settings/presentation/screens/terms_screen.dart';
import '../../features/students/presentation/screens/download_student_data_screen.dart';
import '../../features/public_home/presentation/screens/public_home_screen.dart';
import '../../features/public_home/presentation/screens/teachers_by_subject_screen.dart';
import '../../features/public_home/presentation/screens/teacher_detail_view.dart';
import '../../features/playlists/presentation/screens/playlist_videos_screen.dart';
import '../../features/live_streaming/presentation/cubit/live_streaming_cubit.dart';
import '../../features/live_streaming/presentation/screens/teacher_lives_screen.dart';
import '../../features/live_streaming/presentation/screens/student_lives_screen.dart';
import '../../features/live_streaming/presentation/screens/student_live_room_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final currentPath = state.uri.path;
      
      // Debug log
      print('🔀 Router redirect check for: $currentPath');
      
      // Allow splash screen and dashboard screens without redirect
      final allowedPaths = [
        '/splash',
        '/student-home',
        '/teacher-home',
        '/admin-dashboard',
      ];
      
      if (allowedPaths.contains(currentPath)) {
        print('✅ Allowed path: $currentPath');
        return null;
      }
      
      // Skip redirect for auth pages
      final authPaths = [
        '/login',
        '/teacher-login',
        '/qr-scanner',
        '/student-code-login',
      ];
      
      if (authPaths.contains(currentPath)) {
        print('✅ Auth path: $currentPath');
        return null;
      }
      
      // Allow public pages without redirect
      final publicPaths = [
        '/home',
      ];
      
      if (publicPaths.contains(currentPath) || 
          currentPath.startsWith('/teacher/') || 
          currentPath.startsWith('/subject/')) {
        print('✅ Public path: $currentPath');
        return null;
      }

      // For protected pages, check authentication
      final authCubit = getIt<AuthCubit>();
      final authState = authCubit.state;

      print('🔐 Auth state: ${authState.runtimeType}');

      // Allow AuthInitial to pass through for protected routes
      // This handles cases where the user is logged in but AuthCubit is still initializing
      if (authState is AuthInitial) {
        print('⏳ AuthInitial - allowing access (user might be logged in)');
        return null;
      }

      // If user is explicitly not authenticated, redirect to public home
      if (authState is AuthUnauthenticated) {
        print('❌ Not authenticated - redirecting to /home from $currentPath');
        return '/home';
      }

      // User is authenticated, allow access to all protected routes
      print('✅ Authenticated - allowing access to $currentPath');
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'publicHome',
        builder: (context, state) => const PublicHomeScreen(),
      ),
      GoRoute(
        path: '/teacher/:teacherId',
        name: 'teacherProfile',
        builder: (context, state) {
          final teacherId = state.pathParameters['teacherId']!;
          return TeacherDetailView(teacherId: teacherId);
        },
      ),
      GoRoute(
        path: '/subject/:subjectId',
        name: 'teachersBySubject',
        builder: (context, state) {
          final subjectId = state.pathParameters['subjectId']!;
          return TeachersBySubjectScreen(subjectId: subjectId);
        },
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/teacher-login',
        name: 'teacherLogin',
        builder: (context, state) => const TeacherLoginScreen(),
      ),
      GoRoute(
        path: '/qr-scanner',
        name: 'qrScanner',
        builder: (context, state) => const QRScannerScreen(),
      ),
      GoRoute(
        path: '/student-code-login',
        name: 'studentCodeLogin',
        builder: (context, state) => const StudentCodeLoginScreen(),
      ),
      GoRoute(
        path: '/student-qr-display',
        name: 'studentQRDisplay',
        builder: (context, state) {
          final extra = state.extra as Map<String, String>?;
          return StudentQRDisplayScreen(
            studentId: extra?['studentId'] ?? '',
            studentName: extra?['studentName'] ?? '',
            studentCode: extra?['studentCode'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/admin-dashboard',
        name: 'adminDashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/teacher-home',
        name: 'teacherHome',
        builder: (context, state) {
          // Get user from AuthCubit if not provided
          final providedUser = state.extra as UserModel?;
          if (providedUser != null) {
            return TeacherDashboardScreen(
              teacherId: providedUser.id,
              teacherName: providedUser.name,
            );
          }
          
          // Fallback: get from AuthCubit
          final authCubit = getIt<AuthCubit>();
          final authState = authCubit.state;
          if (authState is AuthAuthenticated) {
            return TeacherDashboardScreen(
              teacherId: authState.user.id,
              teacherName: authState.user.name,
            );
          }
          
          // Should not reach here due to redirect
          return const RoleSelectionScreen();
        },
      ),
      GoRoute(
        path: '/student-home',
        name: 'studentHome',
        builder: (context, state) {
          // Get user from AuthCubit if not provided
          final providedUser = state.extra as UserModel?;
          if (providedUser != null) {
            return BlocProvider(
              create: (context) => getIt<ExamsCubit>(),
              child: StudentDashboardScreen(
                studentId: providedUser.id,
                studentName: providedUser.name,
              ),
            );
          }
          
          // Fallback: get from AuthCubit
          final authCubit = getIt<AuthCubit>();
          final authState = authCubit.state;
          if (authState is AuthAuthenticated) {
            return BlocProvider(
              create: (context) => getIt<ExamsCubit>(),
              child: StudentDashboardScreen(
                studentId: authState.user.id,
                studentName: authState.user.name,
              ),
            );
          }
          
          // Should not reach here due to redirect
          return const RoleSelectionScreen();
        },
      ),
      GoRoute(
        path: '/groups',
        name: 'groups',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return GroupsListScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/group-detail/:groupId',
        name: 'groupDetail',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final group = extra?['group'] as GroupModel;
          final teacherId = extra?['teacherId'] as String;
          return GroupDetailScreen(
            group: group,
            teacherId: teacherId,
          );
        },
      ),
      GoRoute(
        path: '/attendance-sessions',
        name: 'attendanceSessions',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return AttendanceSessionsScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/active-session',
        name: 'activeSession',
        builder: (context, state) {
          final sessionId = state.extra as String?;
          return ActiveSessionScreen(sessionId: sessionId ?? '');
        },
      ),
      GoRoute(
        path: '/attendance-qr-scanner',
        name: 'attendanceQRScanner',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return AttendanceQRScannerScreen(
            sessionId: args?['sessionId'] ?? '',
            teacherId: args?['teacherId'] ?? '',
            groupId: args?['groupId'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/payments',
        name: 'payments',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return PaymentsListScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/payment-types',
        name: 'paymentTypes',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return PaymentTypesScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/payment-dashboard',
        name: 'paymentDashboard',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return PaymentDashboardScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/student-ledger',
        name: 'studentLedger',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return StudentLedgerScreen(
            teacherId: args?['teacherId'] ?? '',
            studentId: args?['studentId'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/reports-dashboard',
        name: 'reportsDashboard',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return ReportsDashboardScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/attendance-report',
        name: 'attendanceReport',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return AttendanceReportScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/payment-report',
        name: 'paymentReport',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return PaymentReportScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/homework-report',
        name: 'homeworkReport',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return HomeworkReportScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/students-report',
        name: 'studentsReport',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return StudentsReportScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/groups-report',
        name: 'groupsReport',
        builder: (context, state) {
          final args = state.extra as Map<String, String>?;
          return GroupsReportScreen(
            teacherId: args?['teacherId'] ?? '',
            teacherName: args?['teacherName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/reports-history',
        name: 'reportsHistory',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return ReportsHistoryScreen(teacherId: teacherId ?? '');
        },
      ),
      // Exams Routes
      GoRoute(
        path: '/exams-list',
        name: 'examsList',
        builder: (context, state) {
          try {
            final extra = state.extra as Map<String, String>?;
            
            String teacherId;
            String teacherName;
            
            if (extra != null && extra.containsKey('teacherId') && extra.containsKey('teacherName')) {
              teacherId = extra['teacherId']!;
              teacherName = extra['teacherName']!;
            } else {
              // Fallback: get from AuthCubit
              final authCubit = getIt<AuthCubit>();
              final authState = authCubit.state;
              
              if (authState is AuthAuthenticated) {
                teacherId = authState.user.id;
                teacherName = authState.user.name;
              } else {
                // Not authenticated - should not reach here
                print('❌ ExamsList route: User not authenticated');
                return const Scaffold(
                  body: Center(
                    child: Text('يرجى تسجيل الدخول أولاً'),
                  ),
                );
              }
            }
            
            print('✅ ExamsList route: Opening with teacherId=$teacherId, teacherName=$teacherName');
            
            return BlocProvider(
              create: (context) => getIt<ExamsCubit>(),
              child: ExamsListScreen(
                teacherId: teacherId,
                teacherName: teacherName,
              ),
            );
          } catch (e, stackTrace) {
            print('❌ ExamsList route error: $e');
            print('Stack trace: $stackTrace');
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('حدث خطأ في فتح صفحة الامتحانات'),
                    const SizedBox(height: 16),
                    Text('$e'),
                  ],
                ),
              ),
            );
          }
        },
      ),
      GoRoute(
        path: '/create-exam',
        name: 'createExam',
        builder: (context, state) {
          try {
            final extra = state.extra as Map<String, String>?;
            
            String teacherId;
            String teacherName;
            
            if (extra != null && extra.containsKey('teacherId') && extra.containsKey('teacherName')) {
              teacherId = extra['teacherId']!;
              teacherName = extra['teacherName']!;
            } else {
              // Fallback: get from AuthCubit
              final authCubit = getIt<AuthCubit>();
              final authState = authCubit.state;
              
              if (authState is AuthAuthenticated) {
                teacherId = authState.user.id;
                teacherName = authState.user.name;
              } else {
                // Not authenticated
                print('❌ CreateExam route: User not authenticated');
                return const Scaffold(
                  body: Center(
                    child: Text('يرجى تسجيل الدخول أولاً'),
                  ),
                );
              }
            }
            
            print('✅ CreateExam route: Opening with teacherId=$teacherId, teacherName=$teacherName');
            
            return MultiBlocProvider(
              providers: [
                BlocProvider(create: (context) => getIt<ExamsCubit>()),
                BlocProvider(create: (context) => getIt<GroupsCubit>()),
              ],
              child: CreateExamScreen(
                teacherId: teacherId,
                teacherName: teacherName,
              ),
            );
          } catch (e, stackTrace) {
            print('❌ CreateExam route error: $e');
            print('Stack trace: $stackTrace');
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('حدث خطأ في فتح صفحة إنشاء الامتحان'),
                    const SizedBox(height: 16),
                    Text('$e'),
                  ],
                ),
              ),
            );
          }
        },
      ),

      GoRoute(
        path: '/add-question',
        name: 'addQuestion',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final questionNumber = extra?['questionNumber'] as int? ?? 1;
          final existingQuestion = extra?['existingQuestion'] as ExamQuestionModel?;
          
          return QuestionFormScreen(
            questionNumber: questionNumber,
            existingQuestion: existingQuestion,
          );
        },
      ),
      GoRoute(
        path: '/add-edit-question',
        name: 'addEditQuestion',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final questionNumber = extra['questionNumber'] as int;
          final existingQuestion = extra['existingQuestion'] as ExamQuestionModel?;
          
          return AddEditQuestionScreen(
            questionNumber: questionNumber,
            existingQuestion: existingQuestion,
          );
        },
      ),
      GoRoute(
        path: '/edit-exam-info',
        name: 'editExamInfo',
        builder: (context, state) {
          final exam = state.extra as ExamModel;
          
          return MultiBlocProvider(
            providers: [
              BlocProvider(create: (context) => getIt<ExamsCubit>()),
              BlocProvider(create: (context) => getIt<GroupsCubit>()),
            ],
            child: EditExamInfoScreen(exam: exam),
          );
        },
      ),
      GoRoute(
        path: '/exam-detail',
        name: 'examDetail',
        builder: (context, state) {
          final exam = state.extra as ExamModel;
          
          return BlocProvider(
            create: (context) => getIt<ExamsCubit>(),
            child: ExamDetailScreen(exam: exam),
          );
        },
      ),
      GoRoute(
        path: '/take-exam',
        name: 'takeExam',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final exam = extra['exam'] as ExamModel;
          final studentId = extra['studentId'] as String;
          final studentName = extra['studentName'] as String;
          
          return BlocProvider(
            create: (context) => getIt<ExamsCubit>(),
            child: TakeExamScreen(
              exam: exam,
              studentId: studentId,
              studentName: studentName,
            ),
          );
        },
      ),
      GoRoute(
        path: '/exam-result',
        name: 'examResult',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final submission = extra['submission'] as ExamSubmissionModel;
          final exam = extra['exam'] as ExamModel;
          
          return ExamResultScreen(
            submission: submission,
            exam: exam,
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) {
          final user = state.extra as UserModel?;
          return SettingsScreen(user: user!);
        },
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) {
          final user = state.extra as UserModel?;
          return ProfileScreen(user: user!);
        },
      ),
      GoRoute(
        path: '/notification-settings',
        name: 'notificationSettings',
        builder: (context, state) {
          final userId = state.extra as String?;
          return NotificationSettingsScreen(userId: userId ?? '');
        },
      ),
      GoRoute(
        path: '/security-settings',
        name: 'securitySettings',
        builder: (context, state) {
          final userId = state.extra as String?;
          return SecuritySettingsScreen(userId: userId ?? '');
        },
      ),
      GoRoute(
        path: '/download-student-data',
        name: 'downloadStudentData',
        builder: (context, state) {
          final teacherId = state.extra as String?;
          return DownloadStudentDataScreen(teacherId: teacherId ?? '');
        },
      ),
      GoRoute(
        path: '/device-management',
        name: 'deviceManagement',
        builder: (context, state) {
          final userId = state.extra as String?;
          return DeviceManagementScreen(userId: userId ?? '');
        },
      ),
      GoRoute(
        path: '/qr-regeneration',
        name: 'qrRegeneration',
        builder: (context, state) {
          final userId = state.extra as String?;
          return QRRegenerationScreen(userId: userId ?? '');
        },
      ),
      GoRoute(
        path: '/about',
        name: 'about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/support',
        name: 'support',
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/privacy-policy',
        name: 'privacyPolicy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/terms',
        name: 'terms',
        builder: (context, state) => const TermsScreen(),
      ),
      // Playlists Routes
      GoRoute(
        path: '/playlist-videos/:teacherId/:playlistId',
        name: 'playlistVideos',
        builder: (context, state) {
          final teacherId = state.pathParameters['teacherId']!;
          final playlistId = state.pathParameters['playlistId']!;
          final extra = state.extra as Map<String, dynamic>?;
          
          // Get user info from AuthCubit (might be null for guests)
          final authCubit = getIt<AuthCubit>();
          final authState = authCubit.state;
          
          String? currentUserId;
          String? currentUserRole;
          bool isGuest = true;
          
          if (authState is AuthAuthenticated) {
            currentUserId = authState.user.id;
            currentUserRole = authState.user.role.name; // Convert enum to string
            isGuest = false;
          }
          
          return PlaylistVideosScreen(
            teacherId: teacherId,
            playlistId: playlistId,
            currentUserId: currentUserId,
            currentUserRole: currentUserRole,
            isGuest: isGuest,
            playlistTitle: extra?['playlistTitle'] as String?,
            playlistAccessType: extra?['accessType'],
          );
        },
      ),
      // Live Streaming Routes
      GoRoute(
        path: '/teacher-lives',
        name: 'teacherLives',
        builder: (context, state) => BlocProvider(
          create: (context) => getIt<LiveStreamingCubit>(),
          child: const TeacherLivesScreen(),
        ),
      ),
      GoRoute(
        path: '/student-lives',
        name: 'studentLives',
        builder: (context, state) => BlocProvider(
          create: (context) => getIt<LiveStreamingCubit>(),
          child: const StudentLivesScreen(),
        ),
      ),
      GoRoute(
        path: '/student-live-room/:liveId',
        name: 'studentLiveRoom',
        builder: (context, state) {
          final liveId = state.pathParameters['liveId']!;
          return BlocProvider(
            create: (context) => getIt<LiveStreamingCubit>(),
            child: StudentLiveRoomScreen(liveId: liveId),
          );
        },
      ),
      // Add more routes as features are created
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.path}'),
      ),
    ),
  );
}
