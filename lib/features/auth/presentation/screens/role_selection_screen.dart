// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/user_model.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> with TickerProviderStateMixin {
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
      begin: const Offset(-1.2, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    // Student button slides from right
    _studentButtonSlideAnimation = Tween<Offset>(
      begin: const Offset(1.2, 0),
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
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBFAF7), Color(0xFFF2F7F7)],
          ),
        ),
        child: Stack(
          children: [
            // Animated background patterns
            ...List.generate(6, (index) {
              return Positioned(
                top: (index % 3) * size.height / 3 - 100,
                left: (index % 2 == 0) ? -100 : null,
                right: (index % 2 == 1) ? -100 : null,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.03),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            // Main content
            SafeArea(
              child: BlocConsumer<AuthCubit, AuthState>(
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
                    // Skip showing snackbar - the auth listener will handle success
                    // The error might be temporary and auth might succeed via listener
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
                            } else if (errorMessage.contains('network') || errorMessage.contains('internet')) {
                              errorMessage = 'خطأ في الاتصال. يرجى التحقق من الإنترنت';
                            } else if (!errorMessage.contains('غير مصرح') && !errorMessage.contains('فشل')) {
                              // Skip generic errors - might be false positives
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(errorMessage),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Logo with scale animation
                          ScaleTransition(
                            scale: _logoScaleAnimation,
                            child: FadeTransition(
                              opacity: _fadeAnimation,
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(32),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      blurRadius: 30,
                                      offset: const Offset(0, 12),
                                    ),
                                    BoxShadow(
                                      color: AppColors.secondary.withValues(alpha: 0.08),
                                      blurRadius: 20,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(22),
                                child: Image.asset(
                                  'assets/images/Logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 50),

                          // App title with slide animation
                          SlideTransition(
                            position: _titleSlideAnimation,
                            child: FadeTransition(
                              opacity: _fadeAnimation,
                              child: Column(
                                children: [
                                  // App Name
                                  RichText(
                                    textAlign: TextAlign.center,
                                    text: const TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Prof',
                                          style: TextStyle(
                                            fontSize: 48,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF12305C),
                                            fontFamily: 'Cairo',
                                            height: 1.2,
                                          ),
                                        ),
                                        TextSpan(
                                          text: 'Zone',
                                          style: TextStyle(
                                            fontSize: 48,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFFEF8A38),
                                            fontFamily: 'Cairo',
                                            height: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Slogan
                                  Text(
                                    '🏆 احلم… 💡 اسعى… 💪 انجح',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      height: 1.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),

                                  const SizedBox(height: 16),

                             
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height:20),

                          // Buttons with individual slide animations
                          Column(
                            children: [
                              // Teacher Button - slides from left
                              SlideTransition(
                                position: _teacherButtonSlideAnimation,
                                child: FadeTransition(
                                  opacity: _fadeAnimation,
                                  child: _RoleButton(
                                    icon: Icons.school_rounded,
                                    title: 'تسجيل دخول كمدرس',
                                    subtitle: 'عبر البريد الإلكتروني',
                                    loadingText: 'جاري التحقق...',
                                    isLoading: isTeacherLoading,
                                    isDisabled: _isAnyButtonProcessing && !isTeacherLoading,
                                    primaryColor: AppColors.secondary,
                                    onTap: () {
                                      if (!_isAnyButtonProcessing) {
                                        context.push('/teacher-login');
                                      }
                                    },
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Student Button - slides from right
                              SlideTransition(
                                position: _studentButtonSlideAnimation,
                                child: FadeTransition(
                                  opacity: _fadeAnimation,
                                  child: _RoleButton(
                                    icon: Icons.qr_code_scanner_rounded,
                                    title: 'تسجيل دخول كطالب',
                                    subtitle: 'عبر QR Code أو كود الطالب',
                                    loadingText: 'يتم التجهيز...',
                                    isLoading: _isNavigatingToStudent,
                                    isDisabled: _isAnyButtonProcessing && !_isNavigatingToStudent,
                                    primaryColor: AppColors.accent,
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
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('خطأ في الاتصال: ${e.toString()}'),
                                            backgroundColor: AppColors.error,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                                           const SizedBox(height: 40),

                                  // Subtitle
                                 
                                  // Guest Login Button
                                  TextButton.icon(
                                    onPressed: () {
                                      context.go('/home');
                                    },
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.person_outline_rounded,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    label: Text(
                                      'تسجيل الدخول كضيف',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                             
                             
                            ],
                          ),

                        // const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
  final Color primaryColor;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.loadingText,
    required this.isLoading,
    this.isDisabled = false,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  State<_RoleButton> createState() => _RoleButtonState();
}

class _RoleButtonState extends State<_RoleButton> with SingleTickerProviderStateMixin {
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
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: widget.primaryColor.withValues(alpha: 0.15),
                  blurRadius: 0,
                  offset: const Offset(8, 0),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isButtonDisabled ? null : widget.onTap,
                borderRadius: BorderRadius.circular(20),
                splashColor: widget.primaryColor.withValues(alpha: 0.1),
                highlightColor: widget.primaryColor.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      // Icon at top center
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              widget.primaryColor,
                              widget.primaryColor.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: widget.primaryColor.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: widget.isLoading
                            ? const Center(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                ),
                              )
                            : Icon(
                                widget.icon,
                                color: Colors.white,
                                size: 36,
                              ),
                      ),

                      const SizedBox(height: 20),

                      // Title
                      Text(
                        widget.isLoading ? widget.loadingText : widget.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: widget.primaryColor,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      if (!widget.isLoading) ...[
                        const SizedBox(height: 6),
                        // Subtitle
                        Text(
                          widget.subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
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

