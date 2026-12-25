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
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Image.asset(
                  'assets/images/Logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),

            const SizedBox(height: 40),

            // App Name
            RichText(
              text: const TextSpan(
                children: [
                  TextSpan(
                    text: 'Prof',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF193a62),
                      fontFamily: 'Cairo',
                    ),
                  ),
                  TextSpan(
                    text: 'Zone',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFec8345),
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Slogan
            const Text(
              'احلم 💡... اسعى 💪... انجح 🏆',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF6B7280),
                fontFamily: 'Cairo',
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 60),

            // Loading indicator
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
