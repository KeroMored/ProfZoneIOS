class ArabicDateUtils {
  /// Get Arabic day name from DateTime
  static String getArabicDayName(DateTime date) {
    switch (date.weekday) {
      case DateTime.saturday:
        return 'السبت';
      case DateTime.sunday:
        return 'الأحد';
      case DateTime.monday:
        return 'الاثنين';
      case DateTime.tuesday:
        return 'الثلاثاء';
      case DateTime.wednesday:
        return 'الأربعاء';
      case DateTime.thursday:
        return 'الخميس';
      case DateTime.friday:
        return 'الجمعة';
      default:
        return '';
    }
  }

  /// Get today's Arabic day name
  static String getTodayArabicDayName() {
    return getArabicDayName(DateTime.now());
  }

  /// Get all Arabic day names
  static List<String> getAllArabicDayNames() {
    return [
      'السبت',
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
    ];
  }
}
