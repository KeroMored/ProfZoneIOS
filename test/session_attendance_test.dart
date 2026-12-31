import 'package:flutter_test/flutter_test.dart';
import 'package:profzone/features/groups/domain/session_attendance.dart';

void main() {
  test('present count wins over the legacy total synced counter', () {
    final a = SessionAttendance.fromDoc({
      'presentCount': 18,
      'attendanceCount': 20,
      'totalStudents': 20,
    });
    expect(a.present, 18);
    expect(a.total, 20);
    expect(a.rate, 90);
    expect(a.countLabel, 'حضر 18 من 20');
  });

  test('falls back to the group student count when the session has none', () {
    final a = SessionAttendance.fromDoc(
      {'presentCount': 9},
      groupStudentCount: 20,
    );
    expect(a.total, 20);
    expect(a.rate, 45);
    expect(a.rateLabel, '45%');
  });

  test('legacy session with only attendanceCount still shows a count', () {
    final a = SessionAttendance.fromDoc({'attendanceCount': 13});
    expect(a.present, 13);
    expect(a.total, 0);
    expect(a.hasRate, isFalse);
    expect(a.rateLabel, isNull);
    expect(a.countLabel, 'حضر 13');
  });

  test('empty counters mean the session needs a repair', () {
    expect(SessionAttendance.needsRepair({}), isTrue);
    expect(SessionAttendance.needsRepair({'presentCount': 0}), isFalse);
  });
}
