import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerTeacherCard, ProfessionalShimmer;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../data/models/subject_model.dart';
import '../../data/models/teacher_public_profile_model.dart';
import '../cubit/public_home_cubit.dart';
import '../cubit/public_home_state.dart';

class TeachersBySubjectScreen extends StatelessWidget {
  final String subjectId;

  const TeachersBySubjectScreen({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context) {
    final subject = SubjectModel.predefinedSubjects.firstWhere(
      (s) => s.id == subjectId,
      orElse: () => SubjectModel.predefinedSubjects.first,
    );

    return BlocProvider(
      create: (_) =>
          getIt<PublicHomeCubit>()..loadTeachersBySubject(subjectId),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              size: context.isMobile ? context.icon(6) : context.icon(5),
              color: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.isMobile ? context.w(2) : context.w(1.5)),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(context.w(2)),
                ),
                child: Icon(
                  subject.icon,
                  color: Colors.white,
                  size: context.isMobile ? context.icon(6) : context.icon(5),
                ),
              ),
              SizedBox(width: context.w(2)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      subject.nameAr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'المدرسون المتاحون',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: context.isMobile ? context.f(3) : context.f(2.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: BlocBuilder<PublicHomeCubit, PublicHomeState>(
          builder: (context, state) {
            if (state is SubjectTeachersLoading) {
              return ListView.builder(
                padding: EdgeInsets.all(context.w(4)),
                itemCount: 6,
                itemBuilder: (_, __) => Container(
                  margin: EdgeInsets.only(bottom: context.h(2)),
                  child: ProfessionalShimmer(
                    child: Container(
                      padding: EdgeInsets.all(context.w(4)),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(context.w(4)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(width: context.w(2.5)),
                          // Photo Shimmer (مربع responsive)
                          Container(
                            width: context.isMobile ? context.w(25) : context.w(20),
                            height: context.isMobile ? context.h(12.5) : context.h(10),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(context.w(3)),
                            ),
                          ),
                          SizedBox(width: context.w(4)),
                          // Content Shimmer
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Name Shimmer
                                Container(
                                  height: context.h(2.25),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(context.w(1)),
                                  ),
                                ),
                                SizedBox(height: context.h(1.5)),
                                // Subjects Row Shimmer
                                Row(
                                  children: [
                                    Container(
                                      width: context.w(17.5),
                                      height: context.h(3),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(context.w(1)),
                                      ),
                                    ),
                                    SizedBox(width: context.w(1.5)),
                                    Container(
                                      width: context.w(15),
                                      height: context.h(3),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(context.w(1)),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: context.h(1)),
                                // Grades Shimmer
                                Row(
                                  children: [
                                    Container(
                                      width: context.w(3.5),
                                      height: context.w(3.5),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(context.w(0.75)),
                                      ),
                                    ),
                                    SizedBox(width: context.w(1)),
                                    Container(
                                      width: context.w(30),
                                      height: context.h(1.5),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(context.w(1)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Arrow Shimmer
                          Container(
                            width: context.w(4),
                            height: context.w(4),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(context.w(0.75)),
                            ),
                          ),
                          SizedBox(width: context.w(3)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            if (state is SubjectTeachersError) {
              return PremiumErrorState(
                message: state.message,
                onRetry: () {
                  context
                      .read<PublicHomeCubit>()
                      .loadTeachersBySubject(subjectId);
                },
              );
            }

            if (state is! SubjectTeachersLoaded) {
              return const Center(child: Text('حدث خطأ'));
            }

            if (state.teachers.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_off,
                      size: context.isMobile ? context.icon(16) : context.icon(13),
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: context.h(2)),
                    Text(
                      'لا يوجد مدرسون متاحون حالياً',
                      style: TextStyle(
                        fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: context.h(0.625)),
                    Text(
                      'لمادة ${subject.nameAr}',
                      style: TextStyle(
                        fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Teachers List (Horizontal Cards)
            return ListView.builder(
              padding: EdgeInsets.all(context.w(4)),
              itemCount: state.teachers.length,
              itemBuilder: (context, index) {
                return _HorizontalTeacherCard(
                  teacher: state.teachers[index],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Horizontal Teacher Card for Subject Teachers Screen
class _HorizontalTeacherCard extends StatelessWidget {
  final TeacherPublicProfileModel teacher;

  const _HorizontalTeacherCard({required this.teacher});

  @override
  Widget build(BuildContext context) {
    // أحجام responsive من نسب الشاشة
    final photoSize = context.isMobile ? context.w(25) : context.w(20);
    final photoHeight = context.isMobile ? context.h(12.5) : context.h(10);
    final photoOffset = context.isMobile ? context.h(1.875) : context.h(1.5);
    final nameSize = context.isMobile ? context.f(4) : context.f(3.5);
    final subjectFontSize = context.isMobile ? 11.0 : 9.5;
    final gradeFontSize = context.isMobile ? 12.0 : 10.5;
    final iconSize = context.isMobile ? 14.0 : 12.0;
    
    return GestureDetector(
      onTap: () => context.push('/teacher/${teacher.id}'),
      child: Container(
        margin: EdgeInsets.only(bottom: context.h(2)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(context.w(4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(width: context.w(2.5)),
            // Teacher Photo (Square with rounded corners) with Hero animation
            Hero(
              tag: 'teacher-${teacher.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(context.w(3))),
                child: Container(
                  width: photoSize,
                  height: photoHeight,
                  color: AppColors.primary.withValues(alpha: 0.1),
                  child: teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty
                      ? OverflowBox(
                          minHeight: photoHeight * 1.3,
                          maxHeight: photoHeight * 1.3,
                          child: Transform.translate(
                            offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * photoOffset),
                            child: CachedNetworkImage(
                              imageUrl: teacher.photoUrl!,
                              key: ValueKey('${teacher.photoUrl}_${teacher.id}'),
                              cacheKey: '${teacher.id}_subject',
                              fit: BoxFit.cover,
                              width: double.infinity,
                              placeholder: (context, url) => Container(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                child: Icon(
                                  Icons.person,
                                  size: photoSize * 0.5,
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        )
                      : Icon(
                          Icons.person,
                          size: photoSize * 0.5,
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                ),
              ),
            ),

            // Teacher Info
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(context.w(3)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Teacher Name
                    Text(
                      teacher.name,
                      style: TextStyle(
                        fontSize: nameSize,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: context.h(0.5)),

                    // Subjects
                    if (teacher.subjects.isNotEmpty)
                      Wrap(
                        spacing: context.w(1.5),
                        runSpacing: context.h(0.5),
                        children: teacher.subjects.take(3).map((subjectId) {
                          final subject = SubjectModel.predefinedSubjects
                              .firstWhere(
                            (s) => s.id == subjectId,
                            orElse: () => SubjectModel.predefinedSubjects.first,
                          );
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.w(2),
                              vertical: context.h(0.3),
                            ),
                            decoration: BoxDecoration(
                              color: subject.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(context.w(1)),
                              border: Border.all(
                                color: subject.color.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              subject.nameAr,
                              style: TextStyle(
                                fontSize: subjectFontSize,
                                fontWeight: FontWeight.w600,
                                color: subject.color,
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                    SizedBox(height: context.h(0.5)),

                    // Grades
                    if (teacher.grades.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.school_outlined,
                            size: iconSize,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: context.w(1)),
                          Expanded(
                            child: Text(
                              teacher.grades.take(3).join(' • '),
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: gradeFontSize,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            // Arrow Icon
            Padding(
              padding: EdgeInsets.only(right: context.w(2)),
              child: Icon(
                Icons.arrow_forward_ios,
                size: context.isMobile ? 16.0 : 14.0,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

