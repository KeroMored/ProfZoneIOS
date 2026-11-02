import 'package:flutter/material.dart';

/// نظام النسب المئوية الشامل - كل حاجة بناءً على حجم الشاشة
/// لا يوجد أي أحجام ثابتة - كل شيء نسبة من الشاشة
class ResponsiveHelper {
  final BuildContext context;
  
  ResponsiveHelper(this.context);
  
  /// الحصول على عرض الشاشة
  double get screenWidth => MediaQuery.of(context).size.width;
  
  /// الحصول على ارتفاع الشاشة
  double get screenHeight => MediaQuery.of(context).size.height;
  
  /// نوع الجهاز (للتحكم في عدد الأعمدة فقط)
  DeviceType get deviceType {
    if (screenWidth < 600) {
      return DeviceType.mobile;
    } else if (screenWidth < 900) {
      return DeviceType.tablet;
    } else {
      return DeviceType.desktop;
    }
  }
  
  /// عدد الأعمدة في Grid حسب الجهاز
  int get gridColumns {
    switch (deviceType) {
      case DeviceType.mobile:
        return 2;
      case DeviceType.tablet:
        return 3;
      case DeviceType.desktop:
        return 4;
    }
  }
  
  /// هل الجهاز موبايل؟
  bool get isMobile => deviceType == DeviceType.mobile;
  
  /// هل الجهاز تابلت؟
  bool get isTablet => deviceType == DeviceType.tablet;
  
  /// هل الجهاز ديسكتوب؟
  bool get isDesktop => deviceType == DeviceType.desktop;
}

enum DeviceType {
  mobile,
  tablet,
  desktop,
}

/// Extension على BuildContext - كل الأحجام بالنسب المئوية
extension ResponsiveExtension on BuildContext {
  ResponsiveHelper get responsive => ResponsiveHelper(this);
  
  // ==================== النسب المئوية ====================
  
  /// نسبة من العرض (width percentage)
  /// مثال: context.w(25) = 25% من عرض الشاشة
  double w(double percentage) {
    return MediaQuery.of(this).size.width * (percentage / 100);
  }
  
  /// نسبة من الارتفاع (height percentage)
  /// مثال: context.h(10) = 10% من ارتفاع الشاشة
  double h(double percentage) {
    return MediaQuery.of(this).size.height * (percentage / 100);
  }
  
  /// نسبة من العرض للخطوط (font percentage based on width)
  /// مثال: context.f(4) = 4% من عرض الشاشة
  double f(double percentage) {
    return MediaQuery.of(this).size.width * (percentage / 100);
  }
  
  /// نسبة من العرض للأيقونات (icon percentage based on width)
  /// مثال: context.icon(6) = 6% من عرض الشاشة
  double icon(double percentage) {
    return MediaQuery.of(this).size.width * (percentage / 100);
  }
  
  // ==================== Quick Access ====================
  
  /// عرض الشاشة
  double get screenWidth => MediaQuery.of(this).size.width;
  
  /// ارتفاع الشاشة
  double get screenHeight => MediaQuery.of(this).size.height;
  
  /// نوع الجهاز
  DeviceType get deviceType => responsive.deviceType;
  bool get isMobile => responsive.isMobile;
  bool get isTablet => responsive.isTablet;
  bool get isDesktop => responsive.isDesktop;
  
  /// عدد أعمدة Grid
  int get gridColumns => responsive.gridColumns;
}

/// النسب القياسية المستخدمة في التطبيق
/// كل الأرقام هنا نسب مئوية من عرض أو ارتفاع الشاشة
class ResponsiveSizes {
  ResponsiveSizes._();
  
  // ==================== الخطوط (Font Sizes) ====================
  // نسب من عرض الشاشة
  static const double tinyText = 3.0;      // 3%
  static const double smallText = 3.5;     // 3.5%
  static const double normalText = 4.0;    // 4%
  static const double mediumText = 4.5;    // 4.5%
  static const double largeText = 5.0;     // 5%
  static const double titleText = 6.0;     // 6%
  static const double headerText = 7.0;    // 7%
  static const double heroText = 8.0;      // 8%
  
  // ==================== الأيقونات (Icon Sizes) ====================
  // نسب من عرض الشاشة
  static const double tinyIcon = 4.0;      // 4%
  static const double smallIcon = 5.0;     // 5%
  static const double normalIcon = 6.0;    // 6%
  static const double mediumIcon = 7.0;    // 7%
  static const double largeIcon = 8.0;     // 8%
  static const double hugeIcon = 10.0;     // 10%
  
  // ==================== المسافات (Spacing) ====================
  // نسب من عرض الشاشة
  static const double tinySpace = 1.0;     // 1%
  static const double smallSpace = 2.0;    // 2%
  static const double normalSpace = 4.0;   // 4%
  static const double mediumSpace = 5.0;   // 5%
  static const double largeSpace = 6.0;    // 6%
  static const double hugeSpace = 8.0;     // 8%
  
  // ==================== العروض (Widths) ====================
  // نسب من عرض الشاشة
  static const double tinyCard = 20.0;     // 20%
  static const double smallCard = 25.0;    // 25%
  static const double normalCard = 40.0;   // 40%
  static const double mediumCard = 60.0;   // 60%
  static const double largeCard = 80.0;    // 80%
  static const double fullCard = 90.0;     // 90%
  
  // ==================== الارتفاعات (Heights) ====================
  // نسب من ارتفاع الشاشة
  static const double tinyHeight = 5.0;    // 5%
  static const double smallHeight = 8.0;   // 8%
  static const double normalHeight = 10.0; // 10%
  static const double mediumHeight = 15.0; // 15%
  static const double largeHeight = 20.0;  // 20%
  static const double bannerHeight = 25.0; // 25%
  static const double heroHeight = 30.0;   // 30%
  
  // ==================== Border Radius ====================
  // نسب من عرض الشاشة
  static const double tinyRadius = 1.0;    // 1%
  static const double smallRadius = 2.0;   // 2%
  static const double normalRadius = 3.0;  // 3%
  static const double mediumRadius = 4.0;  // 4%
  static const double largeRadius = 5.0;   // 5%
}

/// Extension للوصول السريع للنسب القياسية
extension ResponsiveSizesExtension on BuildContext {
  /// استخدم النسب القياسية مباشرة
  /// مثال: context.fontSize.normal = 4% من عرض الشاشة
  _FontSizes get fontSize => _FontSizes(this);
  _IconSizes get iconSize => _IconSizes(this);
  _Spacing get spacing => _Spacing(this);
  _CardSizes get cardSize => _CardSizes(this);
  _Heights get heights => _Heights(this);
  _Radius get radius => _Radius(this);
  
  // Aliases for compatibility
  _Constants get constants => _Constants(this);
  _TextStyles get textStyles => _TextStyles(this);
  
  // Quick helper for old code
  double sp(double size) => f(size / 4); // Convert fixed pixel size to percentage
  double spacingValue(double pixels) => w(pixels / 4);
}

class _Constants {
  final BuildContext context;
  _Constants(this.context);
  
  double get inputHeight => context.h(7);
  int get subjectsGridColumns => context.isMobile ? 3 : (context.isTablet ? 4 : 6);
  double get gridSpacing => context.w(3);
  double get gridChildAspectRatio => 0.85;
  double get emptyStateIconSize => context.w(25);
}

class _TextStyles {
  final BuildContext context;
  _TextStyles(this.context);
  
  TextStyle get h4 => TextStyle(fontSize: context.f(5), fontWeight: FontWeight.bold);
  TextStyle get h5 => TextStyle(fontSize: context.f(4.5), fontWeight: FontWeight.bold);
  TextStyle get bodySmall => TextStyle(fontSize: context.f(3.5));
  TextStyle get caption => TextStyle(fontSize: context.f(3.5));
}

class _FontSizes {
  final BuildContext context;
  _FontSizes(this.context);
  
  double get tiny => context.f(ResponsiveSizes.tinyText);
  double get small => context.f(ResponsiveSizes.smallText);
  double get normal => context.f(ResponsiveSizes.normalText);
  double get medium => context.f(ResponsiveSizes.mediumText);
  double get large => context.f(ResponsiveSizes.largeText);
  double get title => context.f(ResponsiveSizes.titleText);
  double get header => context.f(ResponsiveSizes.headerText);
  double get hero => context.f(ResponsiveSizes.heroText);
}

class _IconSizes {
  final BuildContext context;
  _IconSizes(this.context);
  
  double get xs => context.icon(4);    // Extra small
  double get sm => context.icon(5);    // Small
  double get md => context.icon(6);    // Medium
  double get lg => context.icon(8);    // Large
  double get xl => context.icon(10);   // Extra large
  
  // Aliases
  double get tiny => xs;
  double get small => sm;
  double get normal => md;
  double get medium => md;
  double get large => lg;
  double get huge => xl;
}

class _Spacing {
  final BuildContext context;
  _Spacing(this.context);
  
  double get xxs => context.w(0.5);   // Extra extra small
  double get xs => context.w(1);      // Extra small
  double get sm => context.w(2);      // Small
  double get md => context.w(4);      // Medium
  double get lg => context.w(5);      // Large
  double get xl => context.w(6);      // Extra large
  double get xxl => context.w(8);     // Extra extra large
  
  // Aliases
  double get tiny => xxs;
  double get small => sm;
  double get normal => md;
  double get medium => md;
  double get large => lg;
  double get huge => xxl;
}

class _CardSizes {
  final BuildContext context;
  _CardSizes(this.context);
  
  double get tiny => context.w(ResponsiveSizes.tinyCard);
  double get small => context.w(ResponsiveSizes.smallCard);
  double get normal => context.w(ResponsiveSizes.normalCard);
  double get medium => context.w(ResponsiveSizes.mediumCard);
  double get large => context.w(ResponsiveSizes.largeCard);
  double get full => context.w(ResponsiveSizes.fullCard);
}

class _Heights {
  final BuildContext context;
  _Heights(this.context);
  
  double get tiny => context.h(ResponsiveSizes.tinyHeight);
  double get small => context.h(ResponsiveSizes.smallHeight);
  double get normal => context.h(ResponsiveSizes.normalHeight);
  double get medium => context.h(ResponsiveSizes.mediumHeight);
  double get large => context.h(ResponsiveSizes.largeHeight);
  double get banner => context.h(ResponsiveSizes.bannerHeight);
  double get hero => context.h(ResponsiveSizes.heroHeight);
}

class _Radius {
  final BuildContext context;
  _Radius(this.context);
  
  double get xs => context.w(1);       // Extra small
  double get sm => context.w(2);       // Small
  double get md => context.w(3);       // Medium
  double get lg => context.w(4);       // Large
  double get xl => context.w(5);       // Extra large
  double get circle => context.w(50);  // Full circle
  
  // Aliases
  double get tiny => xs;
  double get small => sm;
  double get normal => md;
  double get medium => lg;
  double get large => xl;
}
