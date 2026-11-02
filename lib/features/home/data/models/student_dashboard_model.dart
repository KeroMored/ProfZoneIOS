import 'package:equatable/equatable.dart';

class TeacherCard extends Equatable {
  final String teacherId;
  final String teacherName;
  final String subject;
  final String? teacherPhotoUrl;
  final String currentGroup;
  final AttendanceSummary attendanceSummary;
  final int homeworkCount;
  final double pendingPayments;
  final int unreadNotifications;
  final String? latestAnnouncement;
  final DateTime? announcementDate;

  const TeacherCard({
    required this.teacherId,
    required this.teacherName,
    required this.subject,
    this.teacherPhotoUrl,
    required this.currentGroup,
    required this.attendanceSummary,
    this.homeworkCount = 0,
    this.pendingPayments = 0.0,
    this.unreadNotifications = 0,
    this.latestAnnouncement,
    this.announcementDate,
  });

  factory TeacherCard.fromFirestore(Map<String, dynamic> json) {
    return TeacherCard(
      teacherId: json['teacherId'] as String,
      teacherName: json['teacherName'] as String,
      subject: json['subject'] as String,
      teacherPhotoUrl: json['teacherPhotoUrl'] as String?,
      currentGroup: json['currentGroup'] as String,
      attendanceSummary: AttendanceSummary.fromFirestore(
        json['attendanceSummary'] as Map<String, dynamic>,
      ),
      homeworkCount: json['homeworkCount'] as int? ?? 0,
      pendingPayments: (json['pendingPayments'] as num?)?.toDouble() ?? 0.0,
      unreadNotifications: json['unreadNotifications'] as int? ?? 0,
      latestAnnouncement: json['latestAnnouncement'] as String?,
      announcementDate: json['announcementDate'] != null
          ? DateTime.parse(json['announcementDate'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        teacherId,
        teacherName,
        subject,
        teacherPhotoUrl,
        currentGroup,
        attendanceSummary,
        homeworkCount,
        pendingPayments,
        unreadNotifications,
        latestAnnouncement,
        announcementDate,
      ];
}

class AttendanceSummary extends Equatable {
  final int present;
  final int absent;
  final int late;
  final int total;

  const AttendanceSummary({
    this.present = 0,
    this.absent = 0,
    this.late = 0,
    this.total = 0,
  });

  double get attendanceRate =>
      total > 0 ? (present / total) * 100 : 0.0;

  factory AttendanceSummary.fromFirestore(Map<String, dynamic> json) {
    return AttendanceSummary(
      present: json['present'] as int? ?? 0,
      absent: json['absent'] as int? ?? 0,
      late: json['late'] as int? ?? 0,
      total: json['total'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [present, absent, late, total];
}

class StudentUpcomingClass extends Equatable {
  final String id;
  final String teacherName;
  final String subject;
  final String groupName;
  final DateTime startTime;
  final DateTime endTime;
  final String location;

  const StudentUpcomingClass({
    required this.id,
    required this.teacherName,
    required this.subject,
    required this.groupName,
    required this.startTime,
    required this.endTime,
    required this.location,
  });

  factory StudentUpcomingClass.fromFirestore(Map<String, dynamic> json) {
    return StudentUpcomingClass(
      id: json['id'] as String,
      teacherName: json['teacherName'] as String,
      subject: json['subject'] as String,
      groupName: json['groupName'] as String,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      location: json['location'] as String,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherName,
        subject,
        groupName,
        startTime,
        endTime,
        location,
      ];
}

class StudentAttendanceRecord extends Equatable {
  final String id;
  final String teacherName;
  final String subject;
  final DateTime date;
  final String status;
  final String? notes;

  const StudentAttendanceRecord({
    required this.id,
    required this.teacherName,
    required this.subject,
    required this.date,
    required this.status,
    this.notes,
  });

  factory StudentAttendanceRecord.fromFirestore(Map<String, dynamic> json) {
    return StudentAttendanceRecord(
      id: json['id'] as String,
      teacherName: json['teacherName'] as String,
      subject: json['subject'] as String,
      date: DateTime.parse(json['date'] as String),
      status: json['status'] as String,
      notes: json['notes'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, teacherName, subject, date, status, notes];
}

class StudentHomework extends Equatable {
  final String id;
  final String teacherName;
  final String subject;
  final String title;
  final String description;
  final DateTime dueDate;
  final String status;
  final int? grade;

  const StudentHomework({
    required this.id,
    required this.teacherName,
    required this.subject,
    required this.title,
    required this.description,
    required this.dueDate,
    this.status = 'pending',
    this.grade,
  });

  factory StudentHomework.fromFirestore(Map<String, dynamic> json) {
    return StudentHomework(
      id: json['id'] as String,
      teacherName: json['teacherName'] as String,
      subject: json['subject'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      status: json['status'] as String? ?? 'pending',
      grade: json['grade'] as int?,
    );
  }

  bool get isOverdue => DateTime.now().isAfter(dueDate) && status == 'pending';

  @override
  List<Object?> get props => [
        id,
        teacherName,
        subject,
        title,
        description,
        dueDate,
        status,
        grade,
      ];
}

class PaymentSummary extends Equatable {
  final double totalPaid;
  final double totalPending;
  final double totalAmount;
  final int paidCount;
  final int pendingCount;

  const PaymentSummary({
    this.totalPaid = 0.0,
    this.totalPending = 0.0,
    this.totalAmount = 0.0,
    this.paidCount = 0,
    this.pendingCount = 0,
  });

  factory PaymentSummary.fromFirestore(Map<String, dynamic> json) {
    return PaymentSummary(
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0.0,
      totalPending: (json['totalPending'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paidCount: json['paidCount'] as int? ?? 0,
      pendingCount: json['pendingCount'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        totalPaid,
        totalPending,
        totalAmount,
        paidCount,
        pendingCount,
      ];
}
