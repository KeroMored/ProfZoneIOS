import 'package:flutter/material.dart';

import '../../../config/theme/app_spacing.dart';

/// Premium page transitions following Material 3 motion principles
class PageTransitions {
  /// Fade + Slide transition (recommended default)
  static Route fadeSlide(Widget page) {
    return PageRouteBuilder(
      transitionDuration: AppDurations.normal,
      reverseTransitionDuration: AppDurations.normal,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 0.05);
        const end = Offset.zero;
        final slideTween = Tween(begin: begin, end: end);
        final curveTween = CurveTween(curve: AppCurves.emphasized);
        final slideAnimation = animation.drive(slideTween.chain(curveTween));
        final fadeAnimation = animation.drive(
          Tween<double>(begin: 0.0, end: 1.0).chain(curveTween),
        );

        return FadeTransition(
          opacity: fadeAnimation,
          child: SlideTransition(
            position: slideAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Scale + Fade transition
  static Route scaleFade(Widget page) {
    return PageRouteBuilder(
      transitionDuration: AppDurations.normal,
      reverseTransitionDuration: AppDurations.normal,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curveTween = CurveTween(curve: AppCurves.emphasized);
        final scaleAnimation = animation.drive(
          Tween<double>(begin: 0.92, end: 1.0).chain(curveTween),
        );
        final fadeAnimation = animation.drive(
          Tween<double>(begin: 0.0, end: 1.0).chain(curveTween),
        );

        return FadeTransition(
          opacity: fadeAnimation,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Shared axis transition (Material 3)
  static Route sharedAxisHorizontal(Widget page) {
    return PageRouteBuilder(
      transitionDuration: AppDurations.normal,
      reverseTransitionDuration: AppDurations.normal,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.1, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: AppCurves.emphasized,
            )),
            child: child,
          ),
        );
      },
    );
  }
}

/// Staggered list animation
class StaggeredListAnimation extends StatelessWidget {
  final int index;
  final Widget child;
  final Duration delay;

  const StaggeredListAnimation({
    super.key,
    required this.index,
    required this.child,
    this.delay = const Duration(milliseconds: 50),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: AppDurations.normal,
      tween: Tween(begin: 0.0, end: 1.0),
      curve: AppCurves.emphasized,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
