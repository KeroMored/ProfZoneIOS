// ignore_for_file: sized_box_for_whitespace

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../notifications/presentation/screens/student_notifications_screen.dart';
import '../../../notifications/presentation/screens/teacher_notifications_screen.dart';
import '../../data/models/subject_model.dart';
import '../../data/models/teacher_public_profile_model.dart';
import '../cubit/public_home_cubit.dart';
import '../cubit/public_home_state.dart';

/// The home page — premium light.
///
/// Same behaviour as before (same cubit, same routes, same notification bell),
/// rebuilt so it reads as one calm surface: cream page, a greeting instead of a
/// logo bar, a soft search pill, a wide featured card, a quiet subject grid and
/// a plain list of teachers. Subject colours are neutralised on purpose — the
/// nine bright colours were what made the page feel like a form.
class PublicHomeScreen extends StatelessWidget {
  const PublicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<PublicHomeCubit>()),
        BlocProvider.value(value: getIt<AuthCubit>()),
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
  bool _hasLoadedData = false;
  PublicHomeLoaded? _lastLoaded;

  @override
  void initState() {
    super.initState();
    if (!_hasLoadedData) {
      _hasLoadedData = true;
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
    super.dispose();
  }

  void _runSearch(String raw) {
    final query = raw.trim();
    if (query.isEmpty) {
      context.read<PublicHomeCubit>().loadHomeData();
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<PublicHomeCubit>().searchTeachers(query);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<PublicHomeCubit, PublicHomeState>(
          builder: (context, state) {
            if (state is PublicHomeLoaded) {
              _lastLoaded = state;
            }
            return Column(
              children: [
                _Header(
                  searchController: _searchController,
                  onSearch: _runSearch,
                  onClear: () {
                    _searchController.clear();
                    context.read<PublicHomeCubit>().loadHomeData();
                  },
                  showBack: state is PublicHomeSearchResults,
                ),
                Expanded(child: _content(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, PublicHomeState state) {
    if (state is PublicHomeSearchResults) {
      return _SearchResults(
        results: state.results,
        onOpen: (id) => context.push('/teacher/$id'),
      );
    }
    if (state is PublicHomeError) {
      return _ErrorView(
        message: state.message,
        onRetry: () => context.read<PublicHomeCubit>().loadHomeData(),
      );
    }
    final loaded = state is PublicHomeLoaded ? state : _lastLoaded;
    if (loaded == null) {
      return const _HomeSkeleton();
    }
    return _HomeBody(
      state: loaded,
      onOpenTeacher: (id) => context.push('/teacher/$id'),
      onOpenSubject: (id) => context.push('/subject/$id'),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final bool showBack;

  const _Header({
    required this.searchController,
    required this.onSearch,
    required this.onClear,
    required this.showBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        context.h(1.2),
        context.w(4),
        context.h(1.6),
      ),
      child: Column(
        children: [
          BlocBuilder<AuthCubit, AuthState>(
            builder: (context, authState) {
              final isAuthed = authState is AuthAuthenticated;
              final user = isAuthed ? authState.user : null;
              return Row(
                children: [
                  _Avatar(
                    photoUrl: user?.profileImageUrl,
                    name: user?.name ?? '',
                  ),
                  SizedBox(width: context.w(3)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: TextStyle(
                            fontFamily: 'Zain',
                            fontSize: context.f(3.1),
                            letterSpacing: 0,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: context.h(0.3)),
                        Text(
                          isAuthed
                              ? _firstName(user?.name ?? '')
                              : 'أهلاً بيك',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Zain',
                            fontSize: context.f(5.2),
                            height: 1.15,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isAuthed)
                    _NotificationBell(user: user!)
                  else
                    _LoginPill(onTap: () => context.push('/login')),
                ],
              );
            },
          ),
          SizedBox(height: context.h(1.8)),
          _SearchPill(
            controller: searchController,
            onSubmitted: onSearch,
            showBack: showBack,
            onBack: onClear,
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'صباح الخير';
    if (hour < 17) return 'نهارك سعيد';
    return 'مساء الخير';
  }

  String _firstName(String full) {
    final trimmed = full.trim();
    if (trimmed.isEmpty) return 'أهلاً بيك';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class _Avatar extends StatelessWidget {
  final String? photoUrl;
  final String name;

  const _Avatar({required this.photoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final size = context.w(11.5);
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '؟' : trimmed.substring(0, 1);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: photoUrl != null && photoUrl!.isNotEmpty
          ? Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _initial(initial, context),
            )
          : _initial(initial, context),
    );
  }

  Widget _initial(String initial, BuildContext context) {
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: 'Zain',
          fontSize: context.f(4.6),
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _LoginPill extends StatelessWidget {
  final VoidCallback onTap;

  const _LoginPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.w(4),
          vertical: context.h(1.1),
        ),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          'تسجيل الدخول',
          style: TextStyle(
            fontFamily: 'Zain',
            fontSize: context.f(3.1),
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  final UserModel user;

  const _NotificationBell({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('user_notifications')
          .doc(user.id)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        final unread = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return GestureDetector(
          onTap: () {
            if (user.isStudent) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentNotificationsScreen(
                    studentId: user.id,
                  ),
                ),
              );
            } else if (user.isTeacher) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TeacherNotificationsScreen(
                    teacherId: user.id,
                    teacherName: user.name,
                  ),
                ),
              );
            }
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: context.w(11.5),
                height: context.w(11.5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: context.icon(5.6),
                  color: AppColors.textPrimary,
                ),
              ),
              if (unread > 0)
                Positioned(
                  top: -2,
                  left: -2,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(1.4),
                      vertical: context.h(0.25),
                    ),
                    constraints: BoxConstraints(minWidth: context.w(4.4)),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Zain',
                        fontSize: context.f(2.3),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchPill extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onBack;
  final bool showBack;

  const _SearchPill({
    required this.controller,
    required this.onSubmitted,
    required this.onBack,
    required this.showBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: context.h(6.8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(width: context.w(4)),
          Icon(
            Icons.search_rounded,
            size: context.icon(5.2),
            color: AppColors.textSecondary,
          ),
          SizedBox(width: context.w(2)),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(3.4),
                letterSpacing: 0,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'دوّر على مدرس أو مادة',
                hintStyle: TextStyle(
                  fontFamily: 'Zain',
                  fontSize: context.f(3.4),
                  letterSpacing: 0,
                  color: AppColors.hint,
                ),
              ),
            ),
          ),
          if (showBack)
            IconButton(
              onPressed: onBack,
              icon: Icon(
                Icons.close_rounded,
                size: context.icon(5),
                color: AppColors.textSecondary,
              ),
            )
          else
            SizedBox(width: context.w(2)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body
// ---------------------------------------------------------------------------

class _HomeBody extends StatelessWidget {
  final PublicHomeLoaded state;
  final ValueChanged<String> onOpenTeacher;
  final ValueChanged<String> onOpenSubject;

  const _HomeBody({
    required this.state,
    required this.onOpenTeacher,
    required this.onOpenSubject,
  });

  @override
  Widget build(BuildContext context) {
    final subjects = SubjectModel.predefinedSubjects.take(9).toList();
    final teachers = state.allTeachers;

    return ListView(
      padding: EdgeInsets.only(bottom: context.h(13)),
      physics: const BouncingScrollPhysics(),
      children: [
        if (state.featuredTeachers.isNotEmpty) ...[
          _SectionTitle(
            title: 'مدرسين مميزين',
            trailing: '${state.featuredTeachers.length}',
          ),
          SizedBox(height: context.h(1.2)),
          SizedBox(
            height: context.h(23),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: context.w(4)),
              physics: const BouncingScrollPhysics(),
              itemCount: state.featuredTeachers.length,
              separatorBuilder: (_, __) => SizedBox(width: context.w(3)),
              itemBuilder: (context, index) {
                final teacher = state.featuredTeachers[index];
                return _FeaturedCard(
                  teacher: teacher,
                  onTap: () => onOpenTeacher(teacher.id),
                );
              },
            ),
          ),
          SizedBox(height: context.h(3)),
        ],
        _SectionTitle(title: 'المواد', trailing: 'شوف الكل'),
        SizedBox(height: context.h(1.4)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.w(4)),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: subjects.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: context.isMobile ? 3 : 4,
              crossAxisSpacing: context.w(3),
              mainAxisSpacing: context.w(3),
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final subject = subjects[index];
              final count =
                  teachers.where((t) => t.subjects.contains(subject.id)).length;
              return _SubjectTile(
                subject: subject,
                teacherCount: count,
                onTap: () => onOpenSubject(subject.id),
              );
            },
          ),
        ),
        SizedBox(height: context.h(3)),
        _SectionTitle(title: 'كل المدرسين', trailing: '${teachers.length}'),
        SizedBox(height: context.h(1.2)),
        if (teachers.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.w(4)),
            child: Container(
              padding: EdgeInsets.all(context.w(4)),
              decoration: BoxDecoration(
                color: AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              child: Text(
                'لسه مفيش مدرسين متاحين. تصفح المواد وتعال تاني بعدين.',
                style: TextStyle(
                  fontFamily: 'Zain',
                  fontSize: context.f(3.2),
                  letterSpacing: 0,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          )
        else
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.w(4)),
            child: Column(
              children: teachers
                  .map(
                    (teacher) => Padding(
                      padding: EdgeInsets.only(bottom: context.h(1.2)),
                      child: _TeacherRow(
                        teacher: teacher,
                        onTap: () => onOpenTeacher(teacher.id),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionTitle({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.w(4)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(4.3),
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(3),
                letterSpacing: 0,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final TeacherPublicProfileModel teacher;
  final VoidCallback onTap;

  const _FeaturedCard({required this.teacher, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: context.w(62),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          border: Border.all(color: AppColors.border),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty)
              Image.network(
                teacher.photoUrl!,
                fit: BoxFit.cover,
                alignment: Alignment(0, teacher.photoAlignmentY ?? 0),
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.surfaceTint,
                ),
              )
            else
              Container(color: AppColors.surfaceTint),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.primaryDark.withValues(alpha: 0.10),
                    AppColors.primaryDark.withValues(alpha: 0.82),
                  ],
                  stops: const [0.35, 0.62, 1.0],
                ),
              ),
            ),
            Positioned(
              left: context.w(3),
              top: context.h(1.4),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.w(2.4),
                  vertical: context.h(0.5),
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: context.icon(3.6),
                      color: AppColors.secondary,
                    ),
                    SizedBox(width: context.w(1)),
                    Text(
                      'مميز',
                      style: TextStyle(
                        fontFamily: 'Zain',
                        fontSize: context.f(2.5),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: context.w(4),
              left: context.w(4),
              bottom: context.h(2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    teacher.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Zain',
                      fontSize: context.f(4.4),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: Colors.white,
                    ),
                  ),
                  if (teacher.grades.isNotEmpty) ...[
                    SizedBox(height: context.h(0.5)),
                    Text(
                      teacher.grades.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Zain',
                        fontSize: context.f(2.9),
                        letterSpacing: 0,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectTile extends StatelessWidget {
  final SubjectModel subject;
  final int teacherCount;
  final VoidCallback onTap;

  const _SubjectTile({
    required this.subject,
    required this.teacherCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: context.w(11),
              height: context.w(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Icon(
                subject.icon,
                size: context.icon(5.4),
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: context.h(1)),
            Text(
              subject.nameAr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(3.1),
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: context.h(0.2)),
            Text(
              teacherCount > 0 ? '$teacherCount مدرس' : '—',
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(2.4),
                letterSpacing: 0,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeacherRow extends StatelessWidget {
  final TeacherPublicProfileModel teacher;
  final VoidCallback onTap;

  const _TeacherRow({required this.teacher, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(context.w(3)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              child: Container(
                width: context.w(13),
                height: context.w(13),
                color: AppColors.surfaceTint,
                child: teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty
                    ? Image.network(
                        teacher.photoUrl!,
                        fit: BoxFit.cover,
                        alignment:
                            Alignment(0, teacher.photoAlignmentY ?? 0),
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.person_rounded,
                          color: AppColors.primary,
                          size: context.icon(6),
                        ),
                      )
                    : Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                        size: context.icon(6),
                      ),
              ),
            ),
            SizedBox(width: context.w(3)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    teacher.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Zain',
                      fontSize: context.f(3.6),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (teacher.grades.isNotEmpty) ...[
                    SizedBox(height: context.h(0.3)),
                    Text(
                      teacher.grades.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Zain',
                        fontSize: context.f(2.7),
                        letterSpacing: 0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_left_rounded,
              size: context.icon(5.4),
              color: AppColors.textDisabled,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search results, error, skeleton
// ---------------------------------------------------------------------------

class _SearchResults extends StatelessWidget {
  final List<TeacherPublicProfileModel> results;
  final ValueChanged<String> onOpen;

  const _SearchResults({required this.results, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: context.icon(14),
              color: AppColors.textDisabled,
            ),
            SizedBox(height: context.h(2)),
            Text(
              'مفيش نتايج',
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(4),
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        context.h(1),
        context.w(4),
        context.h(13),
      ),
      physics: const BouncingScrollPhysics(),
      itemCount: results.length,
      separatorBuilder: (_, __) => SizedBox(height: context.h(1.2)),
      itemBuilder: (context, index) {
        final teacher = results[index];
        return _TeacherRow(
          teacher: teacher,
          onTap: () => onOpen(teacher.id),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.w(8)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: context.icon(13),
              color: AppColors.textDisabled,
            ),
            SizedBox(height: context.h(2)),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Zain',
                fontSize: context.f(3.4),
                letterSpacing: 0,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: context.h(2)),
            TextButton(onPressed: onRetry, child: const Text('جرّب تاني')),
          ],
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar({double widthFactor = 1, double height = 2}) => FractionallySizedBox(
          widthFactor: widthFactor,
          alignment: Alignment.centerRight,
          child: Container(
            height: context.h(height),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        context.h(2),
        context.w(4),
        context.h(13),
      ),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        bar(widthFactor: 0.4, height: 3),
        SizedBox(height: context.h(1)),
        bar(widthFactor: 0.6, height: 2),
        SizedBox(height: context.h(3)),
        Container(
          height: context.h(23),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          ),
        ),
        SizedBox(height: context.h(3)),
        bar(widthFactor: 0.3, height: 2.4),
        SizedBox(height: context.h(1.5)),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: context.w(3),
          mainAxisSpacing: context.w(3),
          childAspectRatio: 1.05,
          children: List.generate(
            6,
            (_) => Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
