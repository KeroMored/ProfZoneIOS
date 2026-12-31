/// عدد الحاضرين ونسبة الحضور لحصة واحدة، مقروءة من مستند الحصة.
///
/// مستند الحصة بيتكتب في أكتر من مسار، فالحقول مش مضمونة كلها:
/// - AttendanceCountService بيزوّد `attendanceCount` (كل السجلات اللي
///   اتزامنت) و`presentCount` (الحاضرين بس) و`totalSynced`.
/// - إنشاء الحصة بيحفظ `totalStudents` و`presentCount` من الموديل.
/// - الحصص القديمة ممكن يكون فيها `attendanceCount` بس.
///
/// القاعدة: الحاضرين = `presentCount` لو موجود، وإلا `attendanceCount`،
/// والإجمالي = `totalStudents`، وإلا عدد طلاب المجموعة. النسبة = الحاضرين ÷
/// الإجمالي، ومش بنعرضها لو الإجمالي صفر.
class SessionAttendance {
  /// عدد الحاضرين في الحصة.
  final int present;

  /// إجمالي طلاب المجموعة وقت الحصة (المقام).
  final int total;

  const SessionAttendance({required this.present, required this.total});

  bool get hasRate => total > 0;

  /// النسبة المئوية (0 لـ 100)، أو null لو مفيش إجمالي.
  double? get rate => hasRate ? (present / total) * 100 : null;

  /// نص النسبة اللي بيتعرض في البيل، مثال «90%».
  String? get rateLabel => hasRate ? '${(rate!).toStringAsFixed(0)}%' : null;

  /// نص العدّاد، مثال «حضر 18 من 20».
  String get countLabel => total > 0 ? 'حضر $present من $total' : 'حضر $present';

  /// مستند الحصة فيه عدّاد ولا لأ؟ لو لأ، محتاج إصلاح من السجلات الحقيقية.
  static bool needsRepair(Map<String, dynamic> data) {
    final present = _int(data['presentCount']);
    final legacy = _int(data['attendanceCount']);
    final total = _int(data['totalStudents']);
    return present == null && legacy == null && total == null;
  }

  factory SessionAttendance.fromDoc(
    Map<String, dynamic> data, {
    int groupStudentCount = 0,
  }) {
    final present = _int(data['presentCount']) ??
        _int(data['attendanceCount']) ??
        _int(data['totalSynced']) ??
        0;
    var total = _int(data['totalStudents']) ?? 0;
    if (total <= 0) total = groupStudentCount;
    return SessionAttendance(present: present, total: total);
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
