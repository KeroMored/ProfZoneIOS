// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import '../../data/models/user_model.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RoleSelectionScreen extends StatefulWidget {
  /// Which of the three primary button treatments to use for the entries.
  final TeacherButtonVariant buttonVariant;

  const RoleSelectionScreen({
    super.key,
    this.buttonVariant = TeacherButtonVariant.plain,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TickerProviderStateMixin {
  bool _isNavigatingToStudent = false;
  bool _isAnyButtonProcessing = false; // Global flag to prevent multiple taps
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<Offset> _titleSlideAnimation;
  late Animation<Offset> _teacherButtonSlideAnimation;
  late Animation<Offset> _studentButtonSlideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _logoScaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // Teacher button slides from left
    _teacherButtonSlideAnimation = Tween<Offset>(
      begin: const Offset(-0.25, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    // Student button slides from right
    _studentButtonSlideAnimation = Tween<Offset>(
      begin: const Offset(0.25, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final headerHeight = MediaQuery.of(context).size.height * 0.46;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          // Reset global processing flag when auth completes
          if (state is AuthAuthenticated || state is AuthError) {
            if (mounted) {
              setState(() => _isAnyButtonProcessing = false);
            }
          }

          if (state is AuthAuthenticated) {
            if (state.user.role == UserRole.admin) {
              context.go('/admin-dashboard');
            } else if (state.user.isTeacher) {
              context.go('/teacher-home', extra: state.user);
            } else if (state.user.isStudent) {
              context.go('/student-home', extra: state.user);
            }
          } else if (state is AuthError) {
            // Only show error if it's a real error (not just intermediate state)
            if (mounted) {
              // Wait a bit to see if auth listener fixes it
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  final currentState = context.read<AuthCubit>().state;
                  // Only show error if still in error state after delay
                  if (currentState is AuthError) {
                    String errorMessage = state.message;
                    if (errorMessage.contains('cancel')) {
                      errorMessage = 'تم إلغاء تسجيل الدخول';
                    } else if (errorMessage.contains('network') ||
                        errorMessage.contains('internet')) {
                      errorMessage = 'خطأ في الاتصال. يرجى التحقق من الإنترنت';
                    } else if (!errorMessage.contains('غير مصرح') &&
                        !errorMessage.contains('فشل')) {
                      // Skip generic errors - might be false positives
                      return;
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(errorMessage),
                        backgroundColor: AppColors.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.all(20),
                      ),
                    );
                  }
                }
              });
            }
          }
        },
        builder: (context, state) {
          final isTeacherLoading = state is AuthLoading;

          // Update global flag based on any loading state
          if (isTeacherLoading || _isNavigatingToStudent) {
            _isAnyButtonProcessing = true;
          } else {
            _isAnyButtonProcessing = false;
          }

          return Column(
            children: [
              SizedBox(
                height: headerHeight,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        AppColors.primaryDark,
                        AppColors.primary,
                        AppColors.accent,
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        bottom: -MediaQuery.of(context).size.width * 0.22,
                        right: -MediaQuery.of(context).size.width * 0.18,
                        child: Container(
                          width: MediaQuery.of(context).size.width * 0.62,
                          height: MediaQuery.of(context).size.width * 0.62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.secondaryDeep.withValues(alpha: 0.42),
                                AppColors.secondaryDeep.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ScaleTransition(
                                scale: _logoScaleAnimation,
                                child: FadeTransition(
                                  opacity: _fadeAnimation,
                                  child: Container(
                                    width: 94,
                                    height: 94,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(29),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primaryDark
                                              .withValues(alpha: 0.22),
                                          blurRadius: 18,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.all(13),
                                    child: Image.asset(
                                      'assets/images/Logo.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: context.h(1.6)),
                              SlideTransition(
                                position: _titleSlideAnimation,
                                child: FadeTransition(
                                  opacity: _fadeAnimation,
                                  child: Column(
                                    children: [
                                      const Text(
                                        'ProfZone',
                                        style: TextStyle(
                                          fontSize: 31,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          height: 1.2,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'احلم… اسعى… انجح',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          height: 1.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Transform.translate(
                  offset: Offset(0, -context.h(3.4)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.w(4.5)),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        context.w(4.5),
                        context.h(2.6),
                        context.w(4.5),
                        context.h(2.2),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.primaryDark.withValues(alpha: 0.10),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 26,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryDeep,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'تسجيل الدخول',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'اختر نوع حسابك للمتابعة',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                SizedBox(height: context.h(3)),
                                SlideTransition(
                                  position: _teacherButtonSlideAnimation,
                                  child: FadeTransition(
                                    opacity: _fadeAnimation,
                                    child: _RoleButton(
                                      icon: Icons.school_rounded,
                                      title: 'تسجيل دخول المدرس',
                                      subtitle: 'عبر البريد الإلكتروني',
                                      loadingText: 'جاري التحقق...',
                                      isLoading: isTeacherLoading,
                                      isDisabled: _isAnyButtonProcessing &&
                                          !isTeacherLoading,
                                      filled: true,
                                      tint: AppColors.primary,
                                      variant: widget.buttonVariant,
                                      onTap: () {
                                        if (!_isAnyButtonProcessing) {
                                          context.push('/teacher-login');
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SlideTransition(
                                  position: _studentButtonSlideAnimation,
                                  child: FadeTransition(
                                    opacity: _fadeAnimation,
                                    child: _RoleButton(
                                      icon: Icons.qr_code_scanner_rounded,
                                      title: 'تسجيل دخول الطالب',
                                      subtitle: 'عبر QR Code أو كود الطالب',
                                      loadingText: 'يتم التجهيز...',
                                      isLoading: _isNavigatingToStudent,
                                      isDisabled: _isAnyButtonProcessing &&
                                          !_isNavigatingToStudent,
                                      filled: false,
                                      tint: AppColors.accent,
                                      variant: widget.buttonVariant,
                                      onTap: () async {
                                        if (_isAnyButtonProcessing) return;

                                        setState(() {
                                          _isNavigatingToStudent = true;
                                          _isAnyButtonProcessing = true;
                                        });

                                        try {
                                          // Sign out any existing user before navigating to student login
                                          final auth = FirebaseAuth.instance;
                                          if (auth.currentUser != null) {
                                            await auth.signOut();
                                          }

                                          if (!mounted) return;
                                          context.push('/qr-scanner');
                                        } catch (e) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'خطأ في الاتصال: ${e.toString()}'),
                                              backgroundColor: AppColors.error,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              margin: const EdgeInsets.all(20),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(() {
                                              _isNavigatingToStudent = false;
                                              _isAnyButtonProcessing = false;
                                            });
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            height: 1,
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: () => context.go('/home'),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 17,
                                    color: AppColors.primary
                                        .withValues(alpha: 0.75),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    'تسجيل الدخول كضيف',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary
                                          .withValues(alpha: 0.75),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoleButton extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String loadingText;
  final bool isLoading;
  final bool isDisabled;
  final bool filled;
  final Color tint;
  final TeacherButtonVariant variant;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.loadingText,
    required this.isLoading,
    this.isDisabled = false,
    required this.filled,
    required this.tint,
    this.variant = TeacherButtonVariant.plain,
    required this.onTap,
  });

  @override
  State<_RoleButton> createState() => _RoleButtonState();
}

class _RoleButtonState extends State<_RoleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isButtonDisabled = widget.isLoading || widget.isDisabled;
    final filled = widget.filled;
    final accent = widget.variant == TeacherButtonVariant.accent;
    final raised = widget.variant == TeacherButtonVariant.raised;
    final radius = accent ? 14.0 : 18.0;
    final rowHeight = accent ? context.h(8.4) : context.h(10.2);

    final titleColor = filled ? Colors.white : AppColors.primary;
    final subtitleColor =
        filled ? Colors.white.withValues(alpha: 0.72) : AppColors.textSecondary;
    final iconTileColor = filled
        ? Colors.white.withValues(alpha: 0.14)
        : widget.tint.withValues(alpha: 0.12);
    final iconColor = filled ? Colors.white : widget.tint;

    return GestureDetector(
      onTapDown: (_) => isButtonDisabled ? null : _pressController.forward(),
      onTapUp: (_) => isButtonDisabled ? null : _pressController.reverse(),
      onTapCancel: () => isButtonDisabled ? null : _pressController.reverse(),
      onTap: isButtonDisabled ? null : widget.onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Opacity(
          opacity: widget.isDisabled ? 0.5 : 1.0,
          child: Container(
            height: rowHeight,
            decoration: BoxDecoration(
              color: filled && !raised ? AppColors.primary : null,
              gradient: filled && raised
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1B4A80), AppColors.primary],
                    )
                  : null,
              borderRadius: BorderRadius.circular(radius),
              border: filled ? null : Border.all(color: AppColors.border),
              boxShadow: filled
                  ? [
                      BoxShadow(
                        color: AppColors.primaryDark
                            .withValues(alpha: raised ? 0.26 : 0.18),
                        blurRadius: raised ? 20 : 16,
                        offset: Offset(0, raised ? 9 : 8),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isButtonDisabled ? null : widget.onTap,
                borderRadius: BorderRadius.circular(radius),
                splashColor: (filled ? Colors.white : widget.tint)
                    .withValues(alpha: 0.08),
                highlightColor: (filled ? Colors.white : widget.tint)
                    .withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: iconTileColor,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: widget.isLoading
                            ? Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: iconColor,
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : Icon(widget.icon, color: iconColor, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.isLoading
                                  ? widget.loadingText
                                  : widget.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                                height: 1.25,
                              ),
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                            ),
                            if (!widget.isLoading) ...[
                              const SizedBox(height: 3),
                              Text(
                                widget.subtitle,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: subtitleColor,
                                  fontWeight: FontWeight.w500,
                                  height: 1.25,
                                ),
                                textAlign: TextAlign.right,
                                textDirection: TextDirection.rtl,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (accent && !widget.isLoading) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_back_rounded,
                          size: 18,
                          color: filled
                              ? Colors.white
                              : AppColors.primary.withValues(alpha: 0.7),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
