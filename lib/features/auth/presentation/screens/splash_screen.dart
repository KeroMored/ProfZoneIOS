import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../auth/data/models/user_model.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

/// Splash — the first thing anyone sees, so it carries the mark.
///
/// Cream-to-teal wash, the logo on a soft card, the wordmark in the logo's own
/// navy and teal, and a hairline loader. No emoji, no busy colour.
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
      final authCubit = context.read<AuthCubit>();

      final authFuture = authCubit.checkAuthStatus();
      final delayFuture = Future.delayed(const Duration(seconds: 2));

      await Future.wait([authFuture, delayFuture]);

      if (!mounted) return;

      final authState = authCubit.state;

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
        context.go('/home');
      }
    } catch (e) {
      if (!mounted) return;
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double logoBox = context.w(34);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBFAF7), Color(0xFFF2F7F7), Color(0xFFE4EFF0)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: logoBox,
                height: logoBox,
                padding: EdgeInsets.all(context.w(2.4)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.w(9)),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      blurRadius: 34,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Image.asset('assets/images/Logo.png', fit: BoxFit.contain),
              ),
              SizedBox(height: context.h(3.4)),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Prof',
                      style: TextStyle(
                        fontSize: context.f(9),
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFamily: 'Zain',
                        letterSpacing: 0,
                      ),
                    ),
                    TextSpan(
                      text: 'Zone',
                      style: TextStyle(
                        fontSize: context.f(9),
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent,
                        fontFamily: 'Zain',
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.h(1)),
              Text(
                'منصة ملوي التعليمية',
                style: TextStyle(
                  fontSize: context.f(3.4),
                  color: AppColors.textSecondary,
                  fontFamily: 'Zain',
                  letterSpacing: 0,
                ),
              ),
              const Spacer(flex: 4),
              SizedBox(
                width: context.w(26),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: Color(0xFFE0E8E9),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                ),
              ),
              SizedBox(height: context.h(4)),
            ],
          ),
        ),
      ),
    );
  }
}
