import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart';
import '../../data/models/subject_model.dart';
import '../../data/models/teacher_public_profile_model.dart';

class HorizontalTeacherBanner extends StatefulWidget {
  final List<TeacherPublicProfileModel> teachers;

  const HorizontalTeacherBanner({super.key, required this.teachers});

  @override
  State<HorizontalTeacherBanner> createState() => _HorizontalTeacherBannerState();
}

class _HorizontalTeacherBannerState extends State<HorizontalTeacherBanner> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
    
    if (widget.teachers.isNotEmpty && widget.teachers.length > 1) {
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!_pageController.hasClients) return;

      _currentPage = (_currentPage + 1) % widget.teachers.length;
      
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.teachers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SizedBox(
          height: context.h(22),
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.teachers.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final teacher = widget.teachers[index];
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: context.w(1)),
                child: _ModernTeacherCard(teacher: teacher),
              );
            },
          ),
        ),
        SizedBox(height: context.h(1.5)),
        // Page Indicators
        if (widget.teachers.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.teachers.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: EdgeInsets.symmetric(horizontal: context.w(1)),
                width: _currentPage == index ? context.w(6) : context.w(2),
                height: context.h(1),
                decoration: BoxDecoration(
                  color: _currentPage == index
                      ? AppColors.primary
                      : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(context.w(1)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ModernTeacherCard extends StatelessWidget {
  final TeacherPublicProfileModel teacher;

  const _ModernTeacherCard({required this.teacher});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/teacher/${teacher.id}'),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background Image with Transform
              Positioned.fill(
                child: ClipRect(
                  child: OverflowBox(
                    maxHeight: double.infinity,
                    child: Transform.translate(
                      offset: Offset(0, (teacher.photoAlignmentY ?? 0.0) * context.h(18.75)), // 18.75% من الارتفاع بدل 150 ثابت
                      child: teacher.photoUrl != null && teacher.photoUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: teacher.photoUrl!,
                              key: ValueKey('${teacher.photoUrl}_${teacher.id}'),
                              cacheKey: '${teacher.id}_banner',
                              fit: BoxFit.cover,
                              width: double.infinity,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[100],
                                child: const Center(
                                  child: ShimmerTeacherCard(),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey[100],
                                child: Icon(
                                  Icons.person,
                                  size: 80,
                                  color: Colors.grey[300],
                                ),
                              ),
                            )
                          : Container(
                              color: Colors.grey[100],
                              child: Icon(
                                Icons.person,
                                size: 80,
                                color: Colors.grey[300],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              
              // Dark Gradient Overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.3),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.3, 0.6, 1.0],
                  ),
                ),
              ),
              
              // Content
              Padding(
                padding: EdgeInsets.all(context.w(5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Star Badge (optional)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.w(3),
                        vertical: context.h(0.75),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(context.w(5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star,
                            size: context.w(3.5),
                            color: const Color(0xFFFBBF24),
                          ),
                          SizedBox(width: context.w(1)),
                          Text(
                            'مميز',
                            style: TextStyle(
                              fontSize: context.f(3),
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Subjects
                    Wrap(
                      spacing: context.w(2),
                      runSpacing: context.w(2),
                      children: teacher.subjects.take(3).map((subjectId) {
                        final subject = SubjectModel.predefinedSubjects.firstWhere(
                          (s) => s.id == subjectId,
                          orElse: () => SubjectModel.predefinedSubjects.first,
                        );
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.w(3),
                            vertical: context.h(0.75),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(context.w(3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                subject.icon,
                                size: context.w(3.5),
                                color: subject.color,
                              ),
                              SizedBox(width: context.w(1.5)),
                              Text(
                                subject.nameAr,
                                style: TextStyle(
                                  fontSize: context.f(3.25),
                                  fontWeight: FontWeight.w600,
                                  color: subject.color,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                    if (teacher.subjects.length > 3)
                      Padding(
                        padding: EdgeInsets.only(top: context.h(1)),
                        child: Text(
                          '+${teacher.subjects.length - 3} مواد أخرى',
                          style: TextStyle(
                            fontSize: context.f(3),
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            shadows: const [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
               
                    SizedBox(height: context.h(0.75)),

                     // Teacher Name
                    Text(
                      teacher.name,
                      style: TextStyle(
                        fontSize: context.f(6),
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                        shadows: const [
                          Shadow(
                            color: Colors.black26,
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

