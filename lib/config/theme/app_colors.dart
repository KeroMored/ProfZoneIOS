import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand Colors from Logo (ألوان الشعار)
  // Primary: #153d6e - Deep Blue (أزرق غامق)
  static const Color primary = Color(0xFF153d6e);
  static const Color primaryLight = Color(0xFF2a5a8f);
  static const Color primaryDark = Color(0xFF0d2847);

  // Secondary: #ec8345 - Orange (برتقالي)
  static const Color secondary = Color(0xFFec8345);
  /// Deeper, less saturated orange for accents on light brand headers.
  static const Color secondaryDeep = Color(0xFFC46A34);
  static const Color secondaryLight = Color(0xFFf0a070);
  static const Color secondaryDark = Color(0xFFd96b2e);

  // Accent: #2f828d - Teal (أخضر مزرق)
  static const Color accent = Color(0xFF2f828d);
  static const Color accentLight = Color(0xFF4ba5b3);
  static const Color accentDark = Color(0xFF1f5a63);

  // Status Colors
  static const Color error = Color(0xFFF44336);
  static const Color errorLight = Color(0xFFFFEBEE);

  static const Color warning = Color(0xFFec8345); // Using secondary color
  static const Color warningLight = Color(0xFFFFF3E0);

  static const Color success = Color(0xFF2f828d); // Using accent color
  static const Color successLight = Color(0xFFE0F2F4);

  static const Color info = Color(0xFF153d6e); // Using primary color
  static const Color infoLight = Color(0xFFE3F2FD);

  // UI Colors
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F5F5);

  // Text Colors
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textDisabled = Color(0xFFBDBDBD);
  static const Color hint = Color(0xFF9E9E9E);

  // Borders & Dividers
  static const Color border = Color(0xFFE0E0E0);
  static const Color divider = Color(0xFFEEEEEE);

  static const Color shadow = Color(0x1A000000);

  // Attendance Status Colors
  static const Color present = Color(0xFF2f828d); // Accent
  static const Color absent = Color(0xFFF44336);
  static const Color late = Color(0xFFec8345); // Secondary
  static const Color excused = Color(0xFF153d6e); // Primary

  // Task Status Colors
  static const Color pending = Color(0xFFec8345); // Secondary
  static const Color completed = Color(0xFF2f828d); // Accent
  static const Color cancelled = Color(0xFFF44336);
  static const Color inProgress = Color(0xFF153d6e); // Primary

  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }
}
