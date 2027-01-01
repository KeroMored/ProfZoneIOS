import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/services/app_update_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Silently check Play Store for a newer version and download it in
      // the background while the splash runs (Android + Play Store only).
      unawaited(AppUpdateService.checkAndDownloadUpdate());

      final authCubit = context.read<AuthCubit>();

      // Start both auth check and minimum splash duration in parallel
      final authFuture = authCubit.checkAuthStatus();
      final delayFuture = Future.delayed(const Duration(seconds: 2));

      // Wait for both to complete
      await Future.wait([authFuture, delayFuture]);

      if (!mounted) return;

      var authState = authCubit.state;

      // محاولة تانية سريعة: أول قراءة بعد فتح التطبيق ممكن تفشل بسبب
      // الشبكة أو Firestore وهو لسه بيصحى، فبنحاول تاني قبل ما نعتبره
      // مش مسجل دخول ونبعته لشاشة الدخول.
      if (authState is! AuthAuthenticated) {
        await Future.delayed(const Duration(milliseconds: 900));
        if (!mounted) return;
        await authCubit.checkAuthStatus();
        if (!mounted) return;
        authState = authCubit.state;
      }

      // Navigate based on auth state
      if (authState is AuthAuthenticated) {
        final user = authState.user;

        switch (user.role) {
          case UserRole.student:
            context.go('/student-home', extra: user);
          case UserRole.teacher:
            context.go('/teacher-home', extra: user);
          case UserRole.admin:
            context.go('/admin-dashboard');
        }
      } else {
        // Not authenticated, go to public home
        context.go('/home');
      }
    } catch (e) {
      // If anything fails during initialization, go to public home
      if (!mounted) return;
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // اللوجو في إطار نضيف بحافة رفيعة بدل الظل التقيل.
              Container(
                width: 128,
                height: 128,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: AppColors.border),
                ),
                child: Image.asset(
                  'assets/images/Logo.png',
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 26),

              // اسم التطبيق بخط التطبيق ولوني البراند.
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Prof',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: 'Zone',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryDeep,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // الشرطة البرتقالية: توقيع التصميم.
              Container(
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.secondaryDeep,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              const SizedBox(height: 14),

              // الكلمات منفصلة بنقط مرسومة، مش إيموجي: خط التطبيق مفيهوش
              // جليف للإيموجي فبيطلع مربع فاضي.
              const _SplashTagline(),

              const SizedBox(height: 46),

              const _SplashDots(),
            ],
          ),
        ),
      ),
    );
  }
}

/// تحميل هادي: تلات نقط بيكبروا ويبهتوا بالتبادل بدل السبينر الدايري.
class _SplashDots extends StatefulWidget {
  const _SplashDots();

  @override
  State<_SplashDots> createState() => _SplashDotsState();
}

class _SplashDotsState extends State<_SplashDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1200),
    vsync: this,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // كل نقطة بتاخد نفس المنحنى بس متأخرة عن اللي قبلها.
            final t = (_controller.value - i * 0.18) % 1.0;
            final pulse = t < 0.5 ? t * 2 : (1 - t) * 2;
            final eased = Curves.easeInOut.transform(pulse.clamp(0.0, 1.0));
            return Padding(
              padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 9),
              child: Opacity(
                opacity: 0.3 + 0.7 * eased,
                child: Container(
                  width: 8 + 3 * eased,
                  height: 8 + 3 * eased,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// سطر الشعار: تلات كلمات بينهم نقط صغيرة بلون البراند.
class _SplashTagline extends StatelessWidget {
  const _SplashTagline();

  static const _style = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        Text('احلم', style: _style),
        SizedBox(width: 7),
        _TaglineDot(),
        SizedBox(width: 7),
        Text('اسعى', style: _style),
        SizedBox(width: 7),
        _TaglineDot(),
        SizedBox(width: 7),
        Text('انجح', style: _style),
      ],
    );
  }
}

class _TaglineDot extends StatelessWidget {
  const _TaglineDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        color: AppColors.secondaryDeep.withValues(alpha: 0.55),
        shape: BoxShape.circle,
      ),
    );
  }
}
