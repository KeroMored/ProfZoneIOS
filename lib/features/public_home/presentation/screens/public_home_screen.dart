// ignore_for_file: sized_box_for_whitespace

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../notifications/presentation/screens/student_notifications_screen.dart';
import '../../../notifications/presentation/screens/teacher_notifications_screen.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerTeacherCard, ProfessionalShimmer;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../data/models/subject_model.dart';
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
            if (state is PublicHomeLoading) {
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
                                  borderRadius: BorderRadius.circular(context.w(2)),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Expanded(
                                child: Container(
                                  height: context.h(3.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(context.w(1)),
                                  ),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Container(
                                width: context.w(10),
                                height: context.w(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(context.w(5)),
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
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: context.isMobile ? 3 : (context.isTablet ? 4 : 6),
                            crossAxisSpacing: context.w(3),
                            mainAxisSpacing: context.w(3),
                            childAspectRatio: 0.75,
                          ),
                          itemCount: 9,
                          itemBuilder: (_, __) => ProfessionalShimmer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(context.w(4)),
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
                  context.read<PublicHomeCubit>().loadHomeData(isManualRetry: true);
                },
              );
            }

            if (state is PublicHomeSearchResults) {
              return _buildSearchResults(context, state);
            }

            if (state is PublicHomeLoaded) {
              return _buildMainContent(context, state);
            }

            return const SizedBox.shrink();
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
          color: Colors.white,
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
                    width: context.w(12),
                    height: context.w(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(context.w(2)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          blurRadius: context.w(1),
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(context.w(2)),
                      child: Image.asset(
                        'assets/images/Logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  SizedBox(width: context.w(3)),
                  // Title with Two Colors
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Prof',
                            style: TextStyle(
                              fontSize: context.f(6),
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF193a62),
                              fontFamily: 'Cairo',
                            ),
                          ),
                          TextSpan(
                            text: 'Zone',
                            style: TextStyle(
                              fontSize: context.f(6),
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFec8345),
                              fontFamily: 'Cairo',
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
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('user_notifications')
                              .doc(user.id)
                              .collection('notifications')
                              .where('isRead', isEqualTo: false)
                              .limit(50) // ✅ Limit notifications for badge (enough for display)
                              .snapshots(),
                          builder: (context, snapshot) {
                            final unreadCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
                            
                            return Stack(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    // Navigate to notifications screen based on user role
                                    if (user.role == 'student') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => StudentNotificationsScreen(
                                            studentId: user.id,
                                          ),
                                        ),
                                      );
                                    } else if (user.role == 'teacher') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TeacherNotificationsScreen(
                                            teacherId: user.id,
                                            teacherName: user.name,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: Icon(
                                    Icons.notifications_outlined,
                                    color: AppColors.primary,
                                    size: context.icon(8),
                                  ),
                                ),
                                // Notification badge with real count
                                if (unreadCount > 0)
                                  Positioned(
                                    right: context.w(1),
                                    top: context.h(0.5),
                                    child: Container(
                                      padding: EdgeInsets.all(context.w(0.5)),
                                      decoration: const BoxDecoration(
                                        color: AppColors.error,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: BoxConstraints(
                                        minWidth: context.w(4),
                                        minHeight: context.w(4),
                                      ),
                                      child: Text(
                                        unreadCount > 99 ? '99+' : '$unreadCount',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: context.f(2.5),
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      }
                      // Show login button for unauthenticated users
                      if (authState is AuthUnauthenticated || authState is AuthInitial) {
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
                      // For loading state, show nothing
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),

              SizedBox(height: context.h(2)),

              // Search Bar
              Container(
                height: context.h(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(context.w(3)),
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  style: TextStyle(
                    fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search for subjects or teachers...',
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: Colors.grey[500],
                      size: context.isMobile ? context.icon(6) : context.icon(5),
                    ),
                    suffixIcon: Padding(
                      padding: EdgeInsets.all(context.w(2)),
                      child: GestureDetector(
                        onTap: () {
                          final query = _searchController.text.trim();
                          if (query.isNotEmpty) {
                            context.read<PublicHomeCubit>().searchTeachers(query);
                          }
                        },
                        child: Container(
                          width: context.w(8),
                          height: context.w(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(context.w(1)),
                          ),
                          child: Icon(
                            Icons.search,
                            color: Colors.white,
                            size: context.isMobile ? context.icon(4) : context.icon(3.5),
                          ),
                        ),
                      ),
                    ),
                    border: InputBorder.none,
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
                        child: Text(
                          'المدرسون المميزون',
                          style: context.textStyles.h4,
                        ),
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Explore Subjects',
                        style: context.textStyles.h4,
                      ),
                 
                    ],
                  ),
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
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(context.w(2)),
                      border: Border.all(
                        color: AppColors.info.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.info,
                          size: context.icon(6),
                        ),
                        SizedBox(width: context.w(2)),
                        Expanded(
                          child: Text(
                            'لا يوجد مدرسون متاحون حالياً. تصفح المواد وتعال لاحقاً!',
                            style: context.textStyles.bodySmall.copyWith(
                              color: AppColors.info,
                              letterSpacing: 0,
                            ),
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
                    crossAxisCount: context.isMobile ? 3 : (context.isTablet ? 4 : 6),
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
                          columnCount: context.isMobile ? 3 : (context.isTablet ? 4 : 6),
                          child: ScaleAnimation(
                            child: FadeInAnimation(
                              child: _buildModernSubjectCard(subject, teacherCount),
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

  Widget _buildModernSubjectCard(SubjectModel subject, int teacherCount) {
    return Builder(
      builder: (context) {
        // أحجام مختلفة حسب الجهاز
        final iconSize = context.isMobile ? context.w(15) : context.w(12);
        final iconHeight = context.isMobile ? context.h(7.5) : context.h(5.5);
        final iconInnerSize = context.isMobile ? context.icon(7) : context.icon(5.5);
        final spacing = context.isMobile ? context.h(1) : context.h(0.6);
        final fontSize = context.isMobile ? context.f(3.2) : context.f(2.8);
        final padding = context.isMobile ? context.w(2) : context.w(1.5);
        
        return GestureDetector(
          onTap: () {
            context.push('/subject/${subject.id}');
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(context.w(4)),
              boxShadow: [
                BoxShadow(
                  color: subject.color.withValues(alpha: 0.25),
                  blurRadius: 2,
                  spreadRadius: 0,
                  offset: const Offset(3, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push('/subject/${subject.id}'),
                borderRadius: BorderRadius.circular(context.w(4)),
                child: Padding(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon Container
                      Container(
                        width: iconSize,
                        height: iconHeight,
                        decoration: BoxDecoration(
                          color: subject.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(context.w(2)),
                        ),
                        child: Center(
                          child: Icon(
                            subject.icon,
                            color: subject.color,
                            size: iconInnerSize,
                          ),
                        ),
                      ),
                      SizedBox(height: spacing),
                      // Subject Name
                      Flexible(
                        child: Text(
                          subject.nameAr,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  
  Widget _buildSearchResults(BuildContext context, PublicHomeSearchResults state) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Header with back
          Container(
            color: Colors.white,
            padding: EdgeInsets.all(context.w(4)),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    size: context.isMobile ? context.icon(6) : context.icon(5),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    context.read<PublicHomeCubit>().loadHomeData();
                  },
                ),
                Expanded(
                  child: Text(
                    'نتائج البحث (${state.results.length})',
                    style: TextStyle(
                      fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                      fontWeight: FontWeight.bold,
                    ),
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
                    Icon(
                      Icons.search_off,
                      size: context.isMobile ? context.icon(25) : context.icon(20),
                      color: Colors.grey,
                    ),
                    SizedBox(height: context.h(2)),
                    Text(
                      'لا توجد نتائج',
                      style: TextStyle(
                        fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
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
                crossAxisCount: context.isMobile ? 2 : (context.isTablet ? 3 : 4),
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
