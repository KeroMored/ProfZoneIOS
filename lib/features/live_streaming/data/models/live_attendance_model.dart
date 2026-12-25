import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class LiveAttendanceModel extends Equatable {
  final String studentId;
  final String liveId;

  /// الاسم اللي الطالب بيكتبه بنفسه وقت الحضور (لو موجود)
  final String? studentName;
  final DateTime? joinedAt;
  final DateTime? leftAt;
  final int totalMinutes;
  final List<DateTime> joins;

  const LiveAttendanceModel({
    required this.studentId,
    required this.liveId,
    this.studentName,
    this.joinedAt,
    this.leftAt,
    this.totalMinutes = 0,
    this.joins = const [],
  });

  factory LiveAttendanceModel.fromFirestore(
      String liveId, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return LiveAttendanceModel(
      studentId: doc.id,
      liveId: liveId,
      studentName: (data['name'] as String?)?.trim(),
      joinedAt: data['joinedAt'] != null
          ? (data['joinedAt'] as Timestamp).toDate()
          : null,
      leftAt: data['leftAt'] != null
          ? (data['leftAt'] as Timestamp).toDate()
          : null,
      totalMinutes: data['totalMinutes'] ?? 0,
      joins: (data['joins'] as List<dynamic>?)
              ?.map((e) => (e as Timestamp).toDate())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'joinedAt': joinedAt != null ? Timestamp.fromDate(joinedAt!) : null,
      'leftAt': leftAt != null ? Timestamp.fromDate(leftAt!) : null,
      'totalMinutes': totalMinutes,
      'joins': joins.map((e) => Timestamp.fromDate(e)).toList(),
    };
  }

  @override
  List<Object?> get props => [
        studentId,
        liveId,
        studentName,
        joinedAt,
        leftAt,
        totalMinutes,
        joins,
      ];
}
