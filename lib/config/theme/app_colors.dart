import 'package:flutter/material.dart';

/// ProfZone palette — premium light.
///
/// Everything here is warm, calm and low-contrast: cream paper instead of
/// cold grey, one deep teal as the only strong colour, and a muted bronze
/// used only for highlights. Names are unchanged from the previous version,
/// so every existing screen keeps compiling.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------
  // Deep teal replaces the old navy. To go back to the logo navy, set
  // primary to 0xFF153D6E, primaryLight to 0xFF2A5A8F and primaryDark to
  // 0xFF0D2847 — nothing else needs to change.
  static const Color primary = Color(0xFF0F5A54);
  static const Color primaryLight = Color(0xFF1E7A72);
  static const Color primaryDark = Color(0xFF083F3B);

  // Muted bronze, used for prices, ratings and small highlights only.
  static const Color secondary = Color(0xFFB9863C);
  static const Color secondaryLight = Color(0xFFD3A463);
  static const Color secondaryDark = Color(0xFF8F6526);

  // Calm green, the second voice of the app.
  static const Color accent = Color(0xFF2E8B6F);
  static const Color accentLight = Color(0xFF4FAA8D);
  static const Color accentDark = Color(0xFF1E6B54);

  // ---------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------
  static const Color error = Color(0xFFCE4B3F);
  static const Color errorLight = Color(0xFFFBEAE7);

  static const Color warning = Color(0xFFB9863C);
  static const Color warningLight = Color(0xFFFAF1E2);

  static const Color success = Color(0xFF2E8B6F);
  static const Color successLight = Color(0xFFE4F1EC);

  static const Color info = Color(0xFF0F5A54);
  static const Color infoLight = Color(0xFFE6EFEE);

  // ---------------------------------------------------------------------
  // Surfaces — warm paper, never pure cold grey
  // ---------------------------------------------------------------------
  static const Color background = Color(0xFFFBF8F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F0E8);
  static const Color surfaceTint = Color(0xFFEDF3F1);

  // ---------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------
  static const Color textPrimary = Color(0xFF14211E);
  static const Color textSecondary = Color(0xFF68766F);
  static const Color textDisabled = Color(0xFFA9B3AE);
  static const Color hint = Color(0xFF9AA5A0);

  // ---------------------------------------------------------------------
  // Lines and shadows
  // ---------------------------------------------------------------------
  static const Color border = Color(0xFFE9E3D7);
  static const Color divider = Color(0xFFF0EBE1);

  static const Color shadow = Color(0x140F2E2B);
  static const Color shadowSoft = Color(0x0A0F2E2B);

  // ---------------------------------------------------------------------
  // Attendance status
  // ---------------------------------------------------------------------
  static const Color present = Color(0xFF2E8B6F);
  static const Color absent = Color(0xFFCE4B3F);
  static const Color late = Color(0xFFB9863C);
  static const Color excused = Color(0xFF3E6E9E);

  // ---------------------------------------------------------------------
  // Task status
  // ---------------------------------------------------------------------
  static const Color pending = Color(0xFFB9863C);
  static const Color completed = Color(0xFF2E8B6F);
  static const Color cancelled = Color(0xFFCE4B3F);
  static const Color inProgress = Color(0xFF0F5A54);

  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }
}
