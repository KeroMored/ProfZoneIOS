import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerTeacherCard, ProfessionalShimmer;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../playlists/presentation/screens/teacher_playlists_for_student_screen.dart';
import '../cubit/public_home_cubit.dart';
import '../cubit/public_home_state.dart';

class TeacherDetailView extends StatelessWidget {
  final String teacherId;

  const TeacherDetailView({super.key, required this.teacherId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PublicHomeCubit>()..loadTeacherProfile(teacherId),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<PublicHomeCubit, PublicHomeState>(
          builder: (context, state) {
            if (state is TeacherProfileLoading) {
              return CustomScrollView(
                slivers: [
                  // AppBar Shimmer
                  SliverAppBar(
                    expandedHeight: context.isMobile ? context.h(40) : context.h(35),
                    toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
                    pinned: true,
                    backgroundColor: AppColors.primary,
                    leading: IconButton(
                      icon: Container(
                        padding: EdgeInsets.all(context.w(2)),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back,
                          color: AppColors.primary,
                          size: context.isMobile ? context.icon(5) : context.icon(4),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Background Gradient
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryLight,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                          // Content Shimmer
                          SafeArea(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                // Profile Photo Shimmer
                                ProfessionalShimmer(
                                  child: Container(
                                    width: context.isMobile ? context.w(35) : context.w(28),
                                    height: context.isMobile ? context.w(35) : context.w(28),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: context.w(1.25),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: context.h(2)),
                                // Name Shimmer
                                ProfessionalShimmer(
                                  child: Container(
                                    width: context.w(45),
                                    height: context.h(3.5),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(context.w(5)),
                                    ),
                                  ),
                                ),
                                SizedBox(height: context.h(3)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Content Shimmer
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(context.w(5)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Action Buttons Shimmer
                          Row(
                            children: [
                              Expanded(
                                child: ProfessionalShimmer(
                                  child: Container(
                                    height: context.h(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(context.w(4)),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Expanded(
                                child: ProfessionalShimmer(
                                  child: Container(
                                    height: context.h(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(context.w(4)),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.h(3)),
                          // Bio Card Shimmer
                          ProfessionalShimmer(
                            child: Container(
                              width: double.infinity,
                              height: context.h(18.75),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(context.w(5)),
                              ),
                            ),
                          ),
                          SizedBox(height: context.h(2)),
                          // Subjects Card Shimmer
                          ProfessionalShimmer(
                            child: Container(
                              width: double.infinity,
                              height: context.h(22.5),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(context.w(5)),
                              ),
                            ),
                          ),
                          SizedBox(height: context.h(2)),
                          // Grades Card Shimmer
                          ProfessionalShimmer(
                            child: Container(
                              width: double.infinity,
                              height: context.h(18.75),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(context.w(5)),
                              ),
                            ),
                          ),
                          SizedBox(height: context.h(4)),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            if (state is TeacherProfileError) {
              return PremiumErrorState(
                message: state.message,
                onRetry: () {
                  context.read<PublicHomeCubit>().loadTeacherProfile(teacherId);
                },
              );
            }

            if (state is! TeacherProfileLoaded) {
              return const Center(child: Text('حدث خطأ'));
            }

            final teacher = state.teacher;

            return CustomScrollView(
              slivers: [
                // Modern Header with Photo
                SliverAppBar(
                  expandedHeight: context.isMobile ? context.h(40) : context.h(35),
                  toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
                  pinned: true,
                  backgroundColor: AppColors.primary,
                  leading: IconButton(
                    icon: Container(
                      padding: EdgeInsets.all(context.w(2)),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: AppColors.primary,
                        size: context.isMobile ? context.icon(5) : context.icon(4),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Background Gradient
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary,
                                AppColors.primaryLight,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),

                        // Content
                        SafeArea(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // Teacher Photo with tap to view full size
                              GestureDetector(
                                onTap: () {
                                  if (teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => _FullScreenImageViewer(
                                          imageUrl: teacher.photoUrl!,
                                          heroTag: 'teacher-$teacherId',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Hero(
                                  tag: 'teacher-$teacherId',
                                  child: Container(
                                    width: context.isMobile ? context.w(35) : context.w(28),
                                    height: context.isMobile ? context.w(35) : context.w(28),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: context.w(1.25),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty
                                          ? OverflowBox(
                                              minHeight: context.isMobile ? context.w(50) : context.w(40),
                                              maxHeight: context.isMobile ? context.w(50) : context.w(40),
                                              child: Transform.translate(
                                                offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * (context.isMobile ? context.h(3.125) : context.h(2.5))),
                                                child: CachedNetworkImage(
                                                  imageUrl: teacher.photoUrl!,
                                                  key: ValueKey('${teacher.photoUrl}_${teacher.id}'),
                                                  cacheKey: '${teacher.id}_profile',
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  placeholder: (context, url) => Container(
                                                    color: Colors.white,
                                                    child: Center(
                                                      child: CircularProgressIndicator(
                                                        color: AppColors.primary,
                                                        strokeWidth: 3,
                                                      ),
                                                    ),
                                                  ),
                                                  errorWidget: (context, url, error) =>
                                                      _buildDefaultAvatar(context),
                                                ),
                                              ),
                                            )
                                          : _buildDefaultAvatar(context),
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: context.h(2)),

                              // Teacher Name
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.w(6),
                                  vertical: context.h(1),
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(context.w(5)),
                                ),
                                child: Text(
                                  teacher.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: context.isMobile ? context.f(6) : context.f(5),
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),

                              SizedBox(height: context.h(3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(context.w(5)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Quick Actions (Call, WhatsApp & Videos)
                        if (teacher.phoneNumber != null) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _ActionButton(
                                  icon: Icons.phone,
                                  label: 'اتصال',
                                  color: AppColors.success,
                                  onPressed: () => _makeCall(teacher.phoneNumber!),
                                ),
                              ),
                              SizedBox(width: context.w(3)),
                              Expanded(
                                child: _ActionButton(
                                  icon: Icons.chat_bubble,
                                  label: 'واتساب',
                                  color: const Color(0xFF25D366),
                                  onPressed: () => _openWhatsApp(context, teacher.phoneNumber!),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.h(1.5)),
                          // Videos Button - Full Width
                          _ActionButton(
                            icon: Icons.video_library,
                            label: 'فيديوهات الشرح',
                            color: Colors.red,
                            onPressed: () {
                              // Navigate to playlists directly (for everyone - students and guests)
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TeacherPlaylistsForStudentScreen(
                                    teacherId: teacher.id,
                                    teacherName: teacher.name,
                                  ),
                                ),
                              );
                            },
                          ),
                          SizedBox(height: context.h(3)),
                        ],

                        // Bio Section
                        if (teacher.bio != null && teacher.bio!.isNotEmpty) ...[
                          _InfoCard(
                            icon: Icons.info_outline,
                            title: 'نبذة عن المدرس',
                            child: Text(
                              teacher.bio!,
                              style: TextStyle(
                                fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
                                height: 1.6,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: context.h(2)),

                
                        _InfoCard(
                          icon: Icons.school,
                          title: 'الصفوف الدراسية',
                          child: teacher.grades.isNotEmpty
                              ? Wrap(
                                  spacing: context.w(2),
                                  runSpacing: context.h(1),
                                  children: teacher.grades.map((grade) {
                                    return _ModernGradeChip(grade: grade);
                                  }).toList(),
                                )
                              : const Text('لا توجد صفوف'),
                        ),

               
                        SizedBox(height: context.h(4)),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Icon(
        Icons.person,
        size: context.isMobile ? context.icon(17.5) : context.icon(14),
        color: AppColors.primary,
      ),
    );
  }

  Future<void> _makeCall(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(BuildContext context, String phoneNumber) async {
    // Remove all non-digit characters except +
    String normalized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '').trim();
    
    // Remove + if exists to work with digits only
    normalized = normalized.replaceAll('+', '');
    
    // Check if number starts with country code
    // If starts with 00, replace with nothing (we'll add + later)
    if (normalized.startsWith('00')) {
      normalized = normalized.substring(2);
    }
    
    // If number starts with 0 (local format), assume it's Egyptian and add 20
    if (normalized.startsWith('0')) {
      normalized = '20${normalized.substring(1)}';
    }
    
    // If number doesn't start with country code, assume Egyptian
    if (!normalized.startsWith('20') && normalized.length == 10) {
      normalized = '20$normalized';
    }
    
    if (normalized.isEmpty || normalized.length < 10) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('رقم الهاتف غير صحيح')),
        );
      }
      return;
    }
    
    final uri = Uri.parse('https://wa.me/$normalized');
    
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح واتساب')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: ${e.toString()}')),
        );
      }
    }
  }
}

/// Modern Action Button
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(context.w(4)),
        child: Container(
          height: context.h(7),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(context.w(4)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: context.isMobile ? context.icon(5.5) : context.icon(4.5),
              ),
              SizedBox(width: context.w(2)),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modern Info Card
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(5)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(context.w(5)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.w(2.5)),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(context.w(3)),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                  size: context.isMobile ? context.icon(5.5) : context.icon(4.5),
                ),
              ),
              SizedBox(width: context.w(3)),
              Text(
                title,
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: context.h(2)),
          child,
        ],
      ),
    );
  }
}

/// Modern Grade Chip
class _ModernGradeChip extends StatelessWidget {
  final String grade;

  const _ModernGradeChip({required this.grade});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.w(3.5),
        vertical: context.h(1),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.secondary,
            AppColors.secondary.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(context.w(3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.school,
            size: context.isMobile ? context.icon(4) : context.icon(3.5),
            color: Colors.white,
          ),
          SizedBox(width: context.w(1.5)),
          Text(
            grade,
            style: TextStyle(
              fontSize: context.isMobile ? context.f(3.2) : context.f(2.8),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full Screen Image Viewer with Hero Animation
class _FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final String heroTag;

  const _FullScreenImageViewer({
    required this.imageUrl,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Stack(
          children: [
            Center(
              child: Hero(
                tag: heroTag,
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    key: ValueKey(imageUrl),
                    fit: BoxFit.contain,
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.height,
                    placeholder: (context, url) => Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    ),
                    errorWidget: (context, url, error) => Center(
                      child: Icon(
                        Icons.error,
                        color: Colors.white,
                        size: context.isMobile ? context.icon(16) : context.icon(13),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Close Button
            SafeArea(
              child: Positioned(
                top: context.h(2),
                right: context.w(4),
                child: Container(
                  width: context.isMobile ? context.w(12) : context.w(10),
                  height: context.isMobile ? context.w(12) : context.w(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: context.isMobile ? context.icon(6) : context.icon(5),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

