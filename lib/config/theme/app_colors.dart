/// ProfZone palette — taken from the logo.
///
/// Colours sampled directly from `assets/images/Logo.png`: the deep navy of the
/// P and of the word "Prof", the teal of the arc and of "Zone", and the orange
/// that closes the gradient. The page stays warm and light; the navy carries
/// text and primary actions, the teal is the second voice, and the orange is
/// used sparingly for highlights so the app reads like the mark.
///
/// Constant names are unchanged from the previous version, so every existing
/// screen keeps compiling.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------
  // Brand — from the logo
  // ---------------------------------------------------------------------
  static const Color primary = Color(0xFF12305C);      // logo navy
  static const Color primaryLight = Color(0xFF1E4C86);
  static const Color primaryDark = Color(0xFF0A1E3C);

  static const Color accent = Color(0xFF28808A);       // logo teal
  static const Color accentLight = Color(0xFF3FA0A9);
  static const Color accentDark = Color(0xFF1B6068);

  static const Color secondary = Color(0xFFEF8A38);    // logo orange
  static const Color secondaryLight = Color(0xFFFE9844);
  static const Color secondaryDark = Color(0xFFC96A1E);

  // ---------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------
  static const Color error = Color(0xFFCE4B3F);
  static const Color errorLight = Color(0xFFFBEAE7);

  static const Color warning = Color(0xFFEF8A38);
  static const Color warningLight = Color(0xFFFDF0E3);

  static const Color success = Color(0xFF28808A);
  static const Color successLight = Color(0xFFE6F2F3);

  static const Color info = Color(0xFF12305C);
  static const Color infoLight = Color(0xFFE9EEF5);

  // ---------------------------------------------------------------------
  // Surfaces — warm paper, never pure cold grey
  // ---------------------------------------------------------------------
  static const Color background = Color(0xFFFBFAF7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F1EA);
  static const Color surfaceTint = Color(0xFFE8F1F2);

  // ---------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------
  static const Color textPrimary = Color(0xFF0F1E33);
  static const Color textSecondary = Color(0xFF64707F);
  static const Color textDisabled = Color(0xFFA6AFBA);
  static const Color hint = Color(0xFF97A2AF);

  // ---------------------------------------------------------------------
  // Lines and shadows
  // ---------------------------------------------------------------------
  static const Color border = Color(0xFFE6E2D9);
  static const Color divider = Color(0xFFEFEBE3);

  static const Color shadow = Color(0x140A1E3C);
  static const Color shadowSoft = Color(0x0A0A1E3C);

  // ---------------------------------------------------------------------
  // Attendance status
  // ---------------------------------------------------------------------
  static const Color present = Color(0xFF28808A);
  static const Color absent = Color(0xFFCE4B3F);
  static const Color late = Color(0xFFEF8A38);
  static const Color excused = Color(0xFF3E6E9E);

  // ---------------------------------------------------------------------
  // Task status
  // ---------------------------------------------------------------------
  static const Color pending = Color(0xFFEF8A38);
  static const Color completed = Color(0xFF28808A);
  static const Color cancelled = Color(0xFFCE4B3F);
  static const Color inProgress = Color(0xFF12305C);

  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }
}
