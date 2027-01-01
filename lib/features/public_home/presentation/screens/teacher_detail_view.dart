import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerTeacherCard, ProfessionalShimmer;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../playlists/presentation/screens/teacher_playlists_for_student_screen.dart';
import '../cubit/public_home_cubit.dart';
import '../widgets/teacher_profile_header.dart';
import '../cubit/public_home_state.dart';

class TeacherDetailView extends StatelessWidget {
  final String teacherId;

  const TeacherDetailView({super.key, required this.teacherId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PublicHomeCubit>()..loadTeacherProfile(teacherId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: BlocBuilder<PublicHomeCubit, PublicHomeState>(
          builder: (context, state) {
            // The skeleton is the real page's shape: same bar, same centred
            // photo, same buttons and cards in the same order, so the content
            // lands without a jump.
            if (state is TeacherProfileLoading) {
              Widget bar(double height, {double width = double.infinity}) {
                return ProfessionalShimmer(
                  child: Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    backgroundColor: AppColors.surface,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    toolbarHeight: 60,
                    titleSpacing: 0,
                    leadingWidth: 60,
                    leading: Center(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 16),
                        child: TeacherIconAction(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'رجوع',
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                    title: const SizedBox.shrink(),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.w(5),
                        context.h(0.5),
                        context.w(5),
                        context.h(1.5),
                      ),
                      child: Column(
                        children: [
                          ProfessionalShimmer(
                            child: Container(
                              width: 124,
                              height: 144,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(34),
                                border: Border.all(color: AppColors.border),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ProfessionalShimmer(
                            child: Container(
                              width: 168,
                              height: 15,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          ProfessionalShimmer(
                            child: Container(
                              width: 96,
                              height: 11,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.w(5),
                        context.h(1.5),
                        context.w(5),
                        context.h(3),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: bar(46)),
                              SizedBox(width: context.w(3)),
                              Expanded(child: bar(46)),
                            ],
                          ),
                          SizedBox(height: context.h(1.5)),
                          bar(46),
                          SizedBox(height: context.h(3)),
                          bar(112),
                          SizedBox(height: context.h(1.5)),
                          bar(96),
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
                // Compact light header: the teacher's photo inline with the
                // name and the thin orange rule, in the same language as the
                // rest of the app. The photo still opens full screen on tap.
                SliverAppBar(
                  pinned: true,
                  backgroundColor: AppColors.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  toolbarHeight: 60,
                  titleSpacing: 0,
                  leadingWidth: 60,
                  leading: Center(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 16),
                      child: TeacherIconAction(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'رجوع',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  title: const SizedBox.shrink(),
                ),

                // The photo opens the page, under the bar, with the name and
                // the grade under it.
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.w(5),
                      context.h(0.5),
                      context.w(5),
                      context.h(1.5),
                    ),
                    child: TeacherProfileHeader(
                      teacher: teacher,
                      onPhotoTap: () {
                        if (teacher.photoUrl != null &&
                            teacher.photoUrl!.isNotEmpty) {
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
                        // معلومات التواصل: كارت مستقل زي كارت الصفوف.
                        StudentInfoCard(
                          icon: Icons.call_outlined,
                          title: 'معلومات التواصل',
                          child: teacher.phoneNumber == null
                              ? const Text(
                                  'مفيش رقم متاح للتواصل',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: _ProfileAction(
                                        icon: Icons.phone_rounded,
                                        label: 'اتصال',
                                        color: AppColors.accent,
                                        onPressed: () =>
                                            _makeCall(teacher.phoneNumber!),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _ProfileAction(
                                        icon: Icons.chat_bubble_outline_rounded,
                                        iconAsset: 'assets/icons/whatsapp.svg',
                                        label: 'واتساب',
                                        color: const Color(0xFF25D366),
                                        onPressed: () => _openWhatsApp(
                                          context,
                                          teacher.phoneNumber!,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        SizedBox(height: context.h(1.5)),

                        // فيديوهات الشرح: كارت مستقل بنفس اللغة.
                        StudentInfoCard(
                          icon: Icons.video_library_outlined,
                          title: 'فيديوهات الشرح',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'كل الفيديوهات المسجلة للمدرس، مرتبة في قوائم.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.6,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _ProfileAction(
                                icon: Icons.play_circle_outline_rounded,
                                label: 'افتح الفيديوهات',
                                color: AppColors.secondaryDeep,
                                fullWidth: true,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          TeacherPlaylistsForStudentScreen(
                                        teacherId: teacher.id,
                                        teacherName: teacher.name,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: context.h(1.5)),

                        // Bio Section
                        if (teacher.bio != null && teacher.bio!.isNotEmpty) ...[
                          StudentInfoCard(
                            icon: Icons.info_outline,
                            title: 'نبذة عن المدرس',
                            child: Text(
                              teacher.bio!,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.6,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: context.h(2)),

                
                        StudentInfoCard(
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
      color: AppColors.primary.withValues(alpha: 0.06),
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

/// Quiet grade chip: white with a hairline border, no heavy fill.
class _ModernGradeChip extends StatelessWidget {
  final String grade;

  const _ModernGradeChip({required this.grade});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.w(3),
        vertical: context.h(0.8),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.school_rounded,
            size: 13,
            color: AppColors.primaryLight,
          ),
          SizedBox(width: context.w(1.5)),
          Text(
            grade,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// زرار صغير جوه كارت: خلفية باهتة من لون الأيقونة، نفس لغة التطبيق.
class _ProfileAction extends StatelessWidget {
  final IconData icon;

  /// لما يتحدد، بيتعرض الأست الصغير ده بدل الأيقونة (زي علامة واتساب الحقيقية).
  final String? iconAsset;
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool fullWidth;

  const _ProfileAction({
    required this.icon,
    this.iconAsset,
    required this.label,
    required this.color,
    required this.onPressed,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (iconAsset != null)
                SvgPicture.asset(
                  iconAsset!,
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                )
              else
                Icon(icon, size: 16, color: color),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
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

