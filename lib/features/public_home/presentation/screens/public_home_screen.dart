// ignore_for_file: sized_box_for_whitespace

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../auth/data/models/user_model.dart'; // ✅ Import UserRole enum
import '../../../notifications/presentation/screens/student_notifications_screen.dart';
import '../../../notifications/presentation/screens/teacher_notifications_screen.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ShimmerTeacherCard, ProfessionalShimmer;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../../shared/widgets/notifications/optimized_notification_bell.dart'; // ✅ Optimized notification bell
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../data/models/subject_model.dart';
import '../widgets/subject_tile.dart';
import '../cubit/public_home_cubit.dart';
import '../cubit/public_home_state.dart';
import '../widgets/horizontal_teacher_banner.dart';
import '../widgets/teacher_card.dart';

class PublicHomeScreen extends StatelessWidget {
  const PublicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          // Don't call loadHomeData here - it will be called in initState
          create: (_) => getIt<PublicHomeCubit>(),
        ),
        BlocProvider.value(
          // Reuse the existing AuthCubit instance
          value: getIt<AuthCubit>(),
        ),
      ],
      child: const _PublicHomeView(),
    );
  }
}

class _PublicHomeView extends StatefulWidget {
  const _PublicHomeView();

  @override
  State<_PublicHomeView> createState() => _PublicHomeViewState();
}

class _PublicHomeViewState extends State<_PublicHomeView> {
  final TextEditingController _searchController = TextEditingController();
  final PageController _bannerController = PageController();
  bool _hasLoadedData = false;

  @override
  void initState() {
    super.initState();
    // Load data only once
    if (!_hasLoadedData) {
      _hasLoadedData = true;
      // Small delay to ensure screen is mounted
      Future.microtask(() {
        if (mounted) {
          context.read<PublicHomeCubit>().loadHomeData();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: BlocBuilder<PublicHomeCubit, PublicHomeState>(
          builder: (context, state) {
            // Any state that is still waiting on data shows the loading
            // shimmer, so the home never opens as an empty white page.
            if (state is PublicHomeLoading ||
                state is PublicHomeInitial ||
                state is PublicHomeSearching ||
                state is TeacherProfileLoading ||
                state is SubjectTeachersLoading) {
              return Column(
                children: [
                  // Shimmer for Header
                  Container(
                    color: Colors.white,
                    padding: EdgeInsets.fromLTRB(
                      context.w(4),
                      context.h(1),
                      context.w(4),
                      context.h(2),
                    ),
                    child: Column(
                      children: [
                        // Top Header Shimmer
                        ProfessionalShimmer(
                          child: Row(
                            children: [
                              Container(
                                width: context.w(12),
                                height: context.w(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(context.w(2)),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Expanded(
                                child: Container(
                                  height: context.h(3.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(context.w(1)),
                                  ),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Container(
                                width: context.w(10),
                                height: context.w(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(context.w(5)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: context.h(2)),
                        // Search Bar Shimmer
                        ProfessionalShimmer(
                          child: Container(
                            height: context.h(7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(context.w(3)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content Shimmer
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.all(context.w(4)),
                      children: [
                        // Ad Banner Shimmer
                        ProfessionalShimmer(
                          child: Container(
                            height: context.h(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(context.w(3)),
                            ),
                          ),
                        ),
                        SizedBox(height: context.h(3)),
                        // Subjects Title Shimmer
                        ProfessionalShimmer(
                          child: Container(
                            height: context.h(3),
                            width: context.w(30),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(context.w(1)),
                            ),
                          ),
                        ),
                        SizedBox(height: context.h(2)),
                        // Subjects Grid Shimmer - responsive columns
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: context.isMobile
                                ? 3
                                : (context.isTablet ? 4 : 6),
                            crossAxisSpacing: context.w(3),
                            mainAxisSpacing: context.w(3),
                            childAspectRatio: 0.75,
                          ),
                          itemCount: 9,
                          itemBuilder: (_, __) => ProfessionalShimmer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(context.w(4)),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: context.h(3)),
                        // Teachers Section Shimmer
                        ProfessionalShimmer(
                          child: Container(
                            height: context.h(3),
                            width: context.w(35),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(context.w(1)),
                            ),
                          ),
                        ),
                        SizedBox(height: context.h(2)),
                        ...List.generate(3, (index) => ShimmerTeacherCard()),
                      ],
                    ),
                  ),
                ],
              );
            }

            if (state is PublicHomeError) {
              return PremiumErrorState(
                title: 'تعذر تحميل البيانات',
                message: state.message,
                retryLabel: 'إعادة المحاولة',
                onRetry: () {
                  // Pass isManualRetry flag to reset retry counter
                  context
                      .read<PublicHomeCubit>()
                      .loadHomeData(isManualRetry: true);
                },
              );
            }

            if (state is PublicHomeSearchResults) {
              return _buildSearchResults(context, state);
            }

            if (state is PublicHomeLoaded) {
              return _buildMainContent(context, state);
            }

            // Anything else still gets something on screen: a clear Arabic
            // message with a retry, never a blank page.
            return PremiumErrorState(
              title: 'تعذر تحميل البيانات',
              message: 'حصلت مشكلة وإحنا بنجيب الصفحة الرئيسية. جرّب تاني.',
              retryLabel: 'إعادة المحاولة',
              onRetry: () {
                context.read<PublicHomeCubit>().loadHomeData(isManualRetry: true);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context, PublicHomeLoaded state) {
    return Column(
      children: [
        // Custom App Bar
        Container(
          color: AppColors.surface,
          padding: EdgeInsets.fromLTRB(
            context.spacing.md,
            context.spacing.xs,
            context.spacing.md,
            context.spacing.md,
          ),
          child: Column(
            children: [
              // Top Header
              Row(
                children: [
                  // Logo Image
                  Container(
                    width: context.w(9.5),
                    height: context.w(9.5),
                    padding: EdgeInsets.all(context.w(0.9)),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(context.w(1.8)),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Image.asset(
                      'assets/images/Logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(width: context.w(2.4)),
                  Container(
                    width: 18,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryDeep,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(width: context.w(2)),
                  // Title with Two Colors
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Prof',
                            style: TextStyle(
                              fontFamily: 'Zain',
                              fontSize: context.f(4.6),
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          TextSpan(
                            text: 'Zone',
                            style: TextStyle(
                              fontFamily: 'Zain',
                              fontSize: context.f(4.6),
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondaryDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Login Button (for unauthenticated) OR Notifications (for authenticated)
                  BlocBuilder<AuthCubit, AuthState>(
                    builder: (context, authState) {
                      // Show notifications icon for authenticated users
                      if (authState is AuthAuthenticated) {
                        final user = authState.user;
                        // ✅ Use OptimizedNotificationBell with polling (97% read reduction)
                        return OptimizedNotificationBell(
                          userId: user.id,
                          userName: user.name,
                          userRole: user.role,
                          iconSize: context.icon(8),
                          onPressed: () {
                            print('🔔 Notification bell pressed!');
                            print('👤 User ID: ${user.id}');
                            print('👤 User Role: ${user.role}');
                            print('👤 User Name: ${user.name}');

                            // Navigate to notifications screen based on user role
                            if (user.role == UserRole.student) {
                              print(
                                  '✅ Navigating to StudentNotificationsScreen...');
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      StudentNotificationsScreen(
                                    studentId: user.id,
                                  ),
                                ),
                              ).then((_) {
                                print(
                                    '✅ Returned from StudentNotificationsScreen');
                              });
                            } else if (user.role == UserRole.teacher) {
                              print(
                                  '✅ Navigating to TeacherNotificationsScreen...');
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      TeacherNotificationsScreen(
                                    teacherId: user.id,
                                    teacherName: user.name,
                                  ),
                                ),
                              ).then((_) {
                                print(
                                    '✅ Returned from TeacherNotificationsScreen');
                              });
                            } else {
                              print('⚠️ Unknown user role: ${user.role}');
                            }
                          },
                        );
                      }
                      // زرار الدخول بيظهر بس لما نتأكد إن مفيش جلسة.
                      // AuthInitial/AuthLoading معناها لسه بنحدد، ووقتها
                      // بنعرض مكان فاضي محايد بدل ما نقول «تسجيل الدخول»
                      // والطالب داخل بالفعل.
                      if (authState is AuthUnauthenticated) {
                        return TextButton(
                          onPressed: () {
                            context.push('/login');
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: EdgeInsets.symmetric(
                              horizontal: context.w(4),
                              vertical: context.h(0.5),
                            ),
                          ),
                          child: Text(
                            'تسجيل الدخول',
                            style: TextStyle(
                              decoration: TextDecoration.underline,
                              letterSpacing: 0,
                              fontSize: context.f(3.5),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }
                      // لسه بنحدد الحالة — مكان محايد بعرض الأيقونة
                      return SizedBox(
                        width: context.icon(8) + context.w(6),
                        child: Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),

              SizedBox(height: context.h(2)),

              // Search Bar
              Container(
                height: context.h(6.2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  style: TextStyle(
                    fontSize:
                        context.isMobile ? context.f(3.1) : context.f(2.8),
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن مادة أو مدرس',
                    hintStyle: TextStyle(
                      color: AppColors.hint,
                      fontSize:
                          context.isMobile ? context.f(3.1) : context.f(2.8),
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondary,
                      size: 19,
                    ),
                    suffixIcon: Padding(
                      padding: EdgeInsets.all(context.w(2)),
                      child: GestureDetector(
                        onTap: () {
                          final query = _searchController.text.trim();
                          if (query.isNotEmpty) {
                            context
                                .read<PublicHomeCubit>()
                                .searchTeachers(query);
                          }
                        },
                        child: Container(
                          width: context.w(7.4),
                          height: context.w(7.4),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.search_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    // The container draws the only border; without these the
                    // theme paints a second one inside it.
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: context.w(4),
                      vertical: context.h(1.5),
                    ),
                  ),
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      context.read<PublicHomeCubit>().searchTeachers(value);
                    } else {
                      context.read<PublicHomeCubit>().loadHomeData();
                    }
                  },
                ),
              ),
            ],
          ),
        ),

        // Scrollable Content
        Expanded(
          child: CustomScrollView(
            slivers: [
              // Featured Teachers Banner
              if (state.featuredTeachers.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: context.h(2)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: context.w(4)),
                        child: const StudentSectionHeader('المدرسون المميزون'),
                      ),
                      SizedBox(height: context.h(1)),
                      HorizontalTeacherBanner(teachers: state.featuredTeachers),
                      SizedBox(height: context.h(1)),
                    ],
                  ),
                ),

              // Explore Subjects Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.w(4),
                    context.h(3),
                    context.w(4),
                    context.h(2),
                  ),
                  // The section header brings its own row; wrapping it in
                  // another Row gave it an unbounded width and the home page
                  // failed to lay out.
                  child: const StudentSectionHeader('المواد'),
                ),
              ),

              // Show message if no teachers available
              if (state.allTeachers.isEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: context.w(4),
                      vertical: context.h(1),
                    ),
                    padding: EdgeInsets.all(context.w(4)),
                    decoration: StudentUi.card(),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        SizedBox(width: context.w(2)),
                        Expanded(
                          child: Text(
                            'لا يوجد مدرسون متاحون حالياً. تصفح المواد وتعال لاحقاً!',
                            style: StudentUi.meta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Subjects Grid with Animation
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: context.w(4)),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        context.isMobile ? 3 : (context.isTablet ? 4 : 6),
                    crossAxisSpacing: context.w(3),
                    mainAxisSpacing: context.w(3),
                    childAspectRatio: 0.75,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index < SubjectModel.predefinedSubjects.length) {
                        final subject = SubjectModel.predefinedSubjects[index];
                        final teacherCount = state.allTeachers
                            .where((t) => t.subjects.contains(subject.id))
                            .length;

                        return AnimationConfiguration.staggeredGrid(
                          position: index,
                          duration: const Duration(milliseconds: 375),
                          columnCount:
                              context.isMobile ? 3 : (context.isTablet ? 4 : 6),
                          child: ScaleAnimation(
                            child: FadeInAnimation(
                              child: SubjectTile(
                                subject: subject,
                                teacherCount: teacherCount,
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                    childCount: SubjectModel.predefinedSubjects.length > 9
                        ? 9
                        : SubjectModel.predefinedSubjects.length,
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(height: context.h(4)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(
      BuildContext context, PublicHomeSearchResults state) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Header with back
          Container(
            color: AppColors.background,
            padding: EdgeInsets.fromLTRB(
              context.w(3),
              context.h(1),
              context.w(4),
              context.h(1),
            ),
            child: Row(
              children: [
                TeacherIconAction(
                  icon: Icons.arrow_forward_rounded,
                  tooltip: 'رجوع',
                  onPressed: () {
                    _searchController.clear();
                    context.read<PublicHomeCubit>().loadHomeData();
                  },
                ),
                SizedBox(width: context.w(3)),
                Expanded(
                  child: StudentPageHeader(
                    title: 'نتائج البحث',
                    subtitle: '${state.results.length} مدرس',
                  ),
                ),
              ],
            ),
          ),

          // Results
          if (state.results.isEmpty)
            Container(
              height: MediaQuery.of(context).size.height - context.h(25),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.search_off_rounded,
                        size: 28,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    SizedBox(height: context.h(1.6)),
                    const Text('لا توجد نتائج', style: StudentUi.sectionTitle),
                    SizedBox(height: context.h(0.6)),
                    const Text(
                      'جرّب اسم مادة أو اسم مدرس تاني',
                      style: StudentUi.meta,
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              padding: EdgeInsets.all(context.w(4)),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:
                    context.isMobile ? 2 : (context.isTablet ? 3 : 4),
                crossAxisSpacing: context.w(3),
                mainAxisSpacing: context.w(3),
                childAspectRatio: 0.75,
              ),
              itemCount: state.results.length,
              itemBuilder: (context, index) {
                return TeacherCard(teacher: state.results[index]);
              },
            ),
        ],
      ),
    );
  }
}
