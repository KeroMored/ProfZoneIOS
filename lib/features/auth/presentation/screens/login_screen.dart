// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/buttons/animated_button.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../../data/models/user_model.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              // Auto redirect based on role
              if (state.user.role == UserRole.admin) {
                context.go('/admin-dashboard');
              } else if (state.user.isTeacher) {
                context.go('/teacher-home', extra: state.user);
              } else if (state.user.isStudent) {
                context.go('/student-home', extra: state.user);
              }
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is AuthLoading) {
              return Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(context.w(5)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // App Logo/Icon
                    Container(
                      width: context.isMobile ? context.w(30) : context.w(25),
                      height: context.isMobile ? context.w(30) : context.w(25),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.school,
                        size: context.isMobile ? context.icon(16) : context.icon(13),
                        color: AppColors.primary,
                      ),
                    ),

                    SizedBox(height: context.h(3)),

                    // Welcome Text
                    Text(
                      'مرحباً بك',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: context.isMobile ? context.f(7) : context.f(6),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: context.h(1)),

                    Text(
                      'منصة ملوي التعليمية',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: context.h(5)),

                    // Google Sign-In Button
                    AnimatedButton(
                      onPressed: () {
                        context.read<AuthCubit>().signInWithGoogle();
                      },
                      label: 'تسجيل الدخول بحساب جوجل',
                      icon: Icons.login,
                      isLoading: state is AuthLoading,
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      height: context.h(7),
                    ),

                    SizedBox(height: context.h(3)),

                    // Divider
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: context.w(4)),
                          child: Text(
                            'أو',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),

                    SizedBox(height: context.h(3)),

                    // Student Login Options
                    Text(
                      'تسجيل دخول الطلاب',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: context.isMobile ? context.f(4.5) : context.f(4),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: context.h(2)),

                    OutlinedButton.icon(
                      onPressed: () {
                        context.push('/qr-scanner');
                      },
                      icon: Icon(
                        Icons.qr_code_scanner,
                        size: context.isMobile ? context.icon(6) : context.icon(5),
                      ),
                      label: Text(
                        'مسح رمز QR',
                        style: TextStyle(
                          fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          vertical: context.isMobile ? context.h(2) : context.h(1.5),
                        ),
                        foregroundColor: AppColors.secondary,
                        side: BorderSide(
                          color: AppColors.secondary,
                          width: context.w(0.5),
                        ),
                      ),
                    ),

                    SizedBox(height: context.h(1.5)),

                    OutlinedButton.icon(
                      onPressed: () {
                        context.push('/student-code-login');
                      },
                      icon: Icon(
                        Icons.school,
                        size: context.isMobile ? context.icon(6) : context.icon(5),
                      ),
                      label: Text(
                        'كود الطالب',
                        style: TextStyle(
                          fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          vertical: context.isMobile ? context.h(2) : context.h(1.5),
                        ),
                        foregroundColor: AppColors.secondary,
                        side: BorderSide(
                          color: AppColors.secondary,
                          width: context.w(0.5),
                        ),
                      ),
                    ),

                    SizedBox(height: context.h(5)),

                    // Note for teachers
                    Container(
                      padding: EdgeInsets.all(context.w(4)),
                      decoration: BoxDecoration(
                        color: AppColors.info.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(context.w(3)),
                        border: Border.all(
                          color: AppColors.info.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.info,
                            size: context.isMobile ? context.icon(5) : context.icon(4.5),
                          ),
                          SizedBox(width: context.w(2)),
                          Expanded(
                            child: Text(
                              'للمعلمين: استخدم تسجيل الدخول بجوجل\nللطلاب: استخدم رمز QR أو كود الطالب',
                              style: TextStyle(
                                color: AppColors.info,
                                fontSize: context.isMobile ? context.f(3.25) : context.f(2.8),
                                   
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
