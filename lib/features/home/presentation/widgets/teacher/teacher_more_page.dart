import 'package:flutter/material.dart';

import '../../../../../config/theme/app_colors.dart';
import '../../../../../core/utils/responsive_helper.dart';
import '../../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../../shared/widgets/teacher/teacher_controls.dart';

/// The teacher "المزيد" page content: a welcome card, one wide card per tool
/// and the account section. Pure presentation; the dashboard owns navigation.
class TeacherMorePage extends StatelessWidget {
  final String name;
  final VoidCallback onLives;
  final VoidCallback onExams;
  final VoidCallback onVideos;
  final VoidCallback onSubscriptions;
  final VoidCallback onPaymentMethods;
  final VoidCallback onHome;
  final VoidCallback onLogout;

  const TeacherMorePage({
    super.key,
    required this.name,
    required this.onLives,
    required this.onExams,
    required this.onVideos,
    required this.onSubscriptions,
    required this.onPaymentMethods,
    required this.onHome,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeacherSurfaceCard(
          rail: false,
          padding: EdgeInsets.fromLTRB(
            context.w(4),
            context.h(1.8),
            context.w(4),
            context.h(1.8),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: TeacherUi.tint(AppColors.primary),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.16),
                  ),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 1,
                    ),
                  ),
                ),
              ),
              SizedBox(width: context.w(3.4)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'أهلاً بك',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      trimmed.isEmpty ? 'مساحة المدرس' : trimmed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const TeacherStatusPill(
                          label: 'مدرس',
                          tone: TeacherTone.accent,
                          icon: Icons.school_rounded,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'كل أدواتك في مكان واحد',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textDisabled,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.h(2.4)),
        const TeacherSectionLabel('أدواتك'),
        TeacherNavCard(
          icon: Icons.video_call_rounded,
          title: 'Live',
          subtitle: 'ابدأ بث مباشر أو راجع لايفاتك',
          tone: TeacherTone.brand,
          onTap: onLives,
        ),
        TeacherNavCard(
          icon: Icons.video_library_rounded,
          title: 'الفيديوهات',
          subtitle: 'قوائم الفيديوهات والدروس المسجلة',
          tone: TeacherTone.brand,
          onTap: onVideos,
        ),
        TeacherNavCard(
          icon: Icons.subscriptions_rounded,
          title: 'اشتراكات الفيديوهات',
          subtitle: 'مين مشترك وطلبات الاشتراك',
          tone: TeacherTone.warm,
          onTap: onSubscriptions,
        ),
        TeacherNavCard(
          icon: Icons.account_balance_wallet_rounded,
          title: 'طرق الدفع',
          subtitle: 'الأرقام اللي الطالب بيحوّل عليها',
          tone: TeacherTone.warm,
          onTap: onPaymentMethods,
        ),
        TeacherNavCard(
          icon: Icons.quiz_rounded,
          title: 'الامتحانات',
          subtitle: 'اعمل امتحاناتك وتابع نتايج الطلاب',
          tone: TeacherTone.accent,
          onTap: onExams,
        ),
        TeacherNavCard(
          icon: Icons.home_rounded,
          title: 'الصفحة الرئيسية',
          subtitle: 'ارجع للواجهة الرئيسية للتطبيق',
          tone: TeacherTone.neutral,
          onTap: onHome,
        ),
        SizedBox(height: context.h(1.2)),
        const TeacherSectionLabel('الحساب'),
        TeacherButton(
          label: 'تسجيل الخروج',
          icon: Icons.logout_rounded,
          style: TeacherButtonStyle.danger,
          onPressed: onLogout,
        ),
        SizedBox(height: context.h(3)),
      ],
    );
  }
}
