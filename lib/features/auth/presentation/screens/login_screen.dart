// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/buttons/animated_button.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../../data/models/user_model.dart';

/// Sign-in — premium light.
///
/// One calm column: the mark, a greeting, a single white card that holds the
/// Google action and the two student ways in, and a quiet note at the end.
/// Behaviour is unchanged: same cubit calls, same routes.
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
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                context.w(5),
                context.h(3),
                context.w(5),
                context.h(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: context.w(20),
                      height: context.w(20),
                      padding: EdgeInsets.all(context.w(2.6)),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(context.w(6)),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Image.asset(
                        'assets/images/Logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  SizedBox(height: context.h(2.6)),
                  Text(
                    'أهلاً بيك',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontSize: context.f(7.4),
                      height: 1.1,
                      letterSpacing: 0,
                    ),
                  ),
                  SizedBox(height: context.h(0.7)),
                  Text(
                    'منصة ملوي التعليمية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: context.f(3.6),
                      letterSpacing: 0,
                    ),
                  ),
                  SizedBox(height: context.h(3.4)),

                  Container(
                    padding: EdgeInsets.all(context.w(4.5)),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedButton(
                          onPressed: () {
                            context.read<AuthCubit>().signInWithGoogle();
                          },
                          label: 'الدخول بحساب جوجل',
                          icon: Icons.login_rounded,
                          isLoading: state is AuthLoading,
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          height: context.h(6.6),
                        ),
                        SizedBox(height: context.h(2.4)),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.divider)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: context.w(3)),
                              child: Text(
                                'أو',
                                style: TextStyle(
                                  color: AppColors.hint,
                                  fontSize: context.f(3.2),
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: AppColors.divider)),
                          ],
                        ),
                        SizedBox(height: context.h(1.6)),
                        Text(
                          'دخول الطلاب',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontSize: context.f(3.9),
                            letterSpacing: 0,
                          ),
                        ),
                        SizedBox(height: context.h(1.4)),
                        _OptionTile(
                          icon: Icons.qr_code_scanner_rounded,
                          title: 'مسح رمز QR',
                          subtitle: 'امسح الكود اللي معاك وادخل على طول',
                          onTap: () => context.push('/qr-scanner'),
                        ),
                        SizedBox(height: context.h(1.2)),
                        _OptionTile(
                          icon: Icons.pin_rounded,
                          title: 'كود الطالب',
                          subtitle: 'اكتب الكود بتاعك لو معندكش QR',
                          onTap: () => context.push('/student-code-login'),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: context.h(2.4)),

                  Container(
                    padding: EdgeInsets.all(context.w(4)),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.accentDark,
                          size: context.icon(4.6),
                        ),
                        SizedBox(width: context.w(2.4)),
                        Expanded(
                          child: Text(
                            'المعلمين بيدخلوا بحساب جوجل. الطلاب بيدخلوا برمز QR أو بكود الطالب.',
                            style: TextStyle(
                              color: AppColors.accentDark,
                              fontSize: context.f(3.2),
                              height: 1.6,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.w(3.4),
            vertical: context.h(1.6),
          ),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: context.w(11),
                height: context.w(11),
                decoration: BoxDecoration(
                  color: AppColors.surfaceTint,
                  borderRadius: BorderRadius.circular(context.w(3.4)),
                ),
                child: Icon(
                  icon,
                  color: AppColors.accentDark,
                  size: context.icon(5.4),
                ),
              ),
              SizedBox(width: context.w(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: context.f(3.7),
                        letterSpacing: 0,
                      ),
                    ),
                    SizedBox(height: context.h(0.3)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: context.f(2.9),
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: context.icon(3.4),
                color: AppColors.hint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
