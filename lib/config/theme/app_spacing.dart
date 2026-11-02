import 'package:flutter/animation.dart';

/// Material 3 & iOS-compliant 8px spacing system
/// Follow 8-point grid for consistent, professional spacing
class AppSpacing {
  AppSpacing._();

  /// 4px - Minimum touch target padding, icon padding
  static const double xxs = 4.0;

  /// 8px - Compact spacing, list item internal padding
  static const double xs = 8.0;

  /// 12px - Small spacing between related elements
  static const double sm = 12.0;

  /// 16px - Default spacing, card padding, list item padding
  static const double md = 16.0;

  /// 20px - Medium-large spacing
  static const double lg = 20.0;

  /// 24px - Section spacing, large gaps
  static const double xl = 24.0;

  /// 32px - Large section spacing
  static const double xxl = 32.0;

  /// 48px - Hero spacing, major sections
  static const double xxxl = 48.0;

  /// 64px - Extra large spacing, splash screens
  static const double huge = 64.0;

  // Screen padding (responsive)
  static const double screenHorizontal = md;
  static const double screenVertical = md;
  static const double screenHorizontalLarge = xl;

  // Component spacing
  static const double cardPadding = md;
  static const double listItemPadding = md;
  static const double buttonPadding = md;
  static const double iconPadding = xs;

  // Section spacing
  static const double sectionSpacing = xl;
  static const double subsectionSpacing = lg;
}

/// Border radius constants for consistent rounded corners
class AppRadius {
  AppRadius._();

  /// 4px - Minimal rounding
  static const double xxs = 4.0;

  /// 8px - Small rounding, chips
  static const double xs = 8.0;

  /// 12px - Medium rounding, buttons
  static const double sm = 12.0;

  /// 16px - Default rounding, cards
  static const double md = 16.0;

  /// 20px - Large rounding
  static const double lg = 20.0;

  /// 24px - Extra large rounding
  static const double xl = 24.0;

  /// 28px - Hero rounding
  static const double xxl = 28.0;

  /// 32px - Maximum rounding
  static const double xxxl = 32.0;

  /// Full circle
  static const double circle = 9999.0;
}

/// Animation durations for consistent motion
class AppDurations {
  AppDurations._();

  /// 100ms - Instant feedback
  static const Duration instant = Duration(milliseconds: 100);

  /// 200ms - Fast transitions, button presses
  static const Duration fast = Duration(milliseconds: 200);

  /// 300ms - Standard transitions, most animations
  static const Duration normal = Duration(milliseconds: 300);

  /// 400ms - Slower transitions
  static const Duration medium = Duration(milliseconds: 400);

  /// 500ms - Slow transitions, complex animations
  static const Duration slow = Duration(milliseconds: 500);

  /// 800ms - Very slow, hero animations
  static const Duration verySlow = Duration(milliseconds: 800);

  /// 1000ms - Extra slow, full-screen transitions
  static const Duration extraSlow = Duration(milliseconds: 1000);
}

/// Animation curves following Material Design motion principles
class AppCurves {
  AppCurves._();

  /// Emphasized easing - Material 3 standard for most animations
  static const emphasized = Curves.easeInOutCubicEmphasized;

  /// Standard easing - Smooth in and out
  static const standard = Curves.easeInOut;

  /// Decelerate - Slows down at the end
  static const decelerate = Curves.easeOut;

  /// Accelerate - Speeds up at the start
  static const accelerate = Curves.easeIn;

  /// Emphasized decelerate - Material 3 for enter animations
  static const emphasizedDecelerate = Curves.easeOutCubic;

  /// Emphasized accelerate - Material 3 for exit animations
  static const emphasizedAccelerate = Curves.easeInCubic;

  /// Bounce - Playful animations
  static const bounce = Curves.bounceOut;

  /// Elastic - Spring-like animations
  static const elastic = Curves.elasticOut;
}

/// Elevation levels for consistent shadows
class AppElevation {
  AppElevation._();

  static const double none = 0.0;
  static const double minimal = 1.0;
  static const double low = 2.0;
  static const double medium = 4.0;
  static const double high = 8.0;
  static const double veryHigh = 12.0;
  static const double max = 16.0;
}

/// Icon sizes for consistent iconography
class AppIconSize {
  AppIconSize._();

  static const double xxs = 12.0;
  static const double xs = 16.0;
  static const double sm = 20.0;
  static const double md = 24.0;
  static const double lg = 32.0;
  static const double xl = 48.0;
  static const double xxl = 64.0;
  static const double huge = 96.0;
}
