import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ReportType {
  attendance,
  homework,
  payments,
  students,
  groups,
}

enum ReportPeriod {
  weekly,
  monthly,
  yearly,
  custom,
}

enum ReportFormat {
  pdf,
  excel,
  both,
}

class ReportModel extends Equatable {
  final String id;
  final String teacherId;
  final String teacherName;
  final ReportType type;
  final ReportPeriod period;
  final DateTime startDate;
  final DateTime endDate;
  final Map<String, dynamic> filters;
  final Map<String, dynamic> data;
  final String? pdfUrl;
  final String? excelUrl;
  final DateTime createdAt;

  const ReportModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.type,
    required this.period,
    required this.startDate,
    required this.endDate,
    this.filters = const {},
    this.data = const {},
    this.pdfUrl,
    this.excelUrl,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        teacherId,
        type,
        period,
        startDate,
        endDate,
        filters,
        data,
        pdfUrl,
        excelUrl,
        createdAt,
      ];

  ReportModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    ReportType? type,
    ReportPeriod? period,
    DateTime? startDate,
    DateTime? endDate,
    Map<String, dynamic>? filters,
    Map<String, dynamic>? data,
    String? pdfUrl,
    String? excelUrl,
    DateTime? createdAt,
  }) {
    return ReportModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      type: type ?? this.type,
      period: period ?? this.period,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      filters: filters ?? this.filters,
      data: data ?? this.data,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      excelUrl: excelUrl ?? this.excelUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'type': type.name,
      'period': period.name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'filters': filters,
      'data': data,
      'pdfUrl': pdfUrl,
      'excelUrl': excelUrl,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      teacherName: json['teacherName'] as String,
      type: ReportType.values.firstWhere((e) => e.name == json['type']),
      period: ReportPeriod.values.firstWhere((e) => e.name == json['period']),
      startDate: (json['startDate'] as Timestamp).toDate(),
      endDate: (json['endDate'] as Timestamp).toDate(),
      filters: Map<String, dynamic>.from(json['filters'] ?? {}),
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      pdfUrl: json['pdfUrl'] as String?,
      excelUrl: json['excelUrl'] as String?,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }
}

class AttendanceReportData extends Equatable {
  final int totalSessions;
  final int totalStudents;
  final int totalPresent;
  final int totalAbsent;
  final double attendanceRate;
  final Map<String, int> studentAttendance;
  final Map<String, int> dailyAttendance;
  final List<Map<String, dynamic>> details;

  const AttendanceReportData({
    required this.totalSessions,
    required this.totalStudents,
    required this.totalPresent,
    required this.totalAbsent,
    required this.attendanceRate,
    required this.studentAttendance,
    required this.dailyAttendance,
    required this.details,
  });

  @override
  List<Object?> get props => [
        totalSessions,
        totalStudents,
        totalPresent,
        totalAbsent,
        attendanceRate,
        studentAttendance,
        dailyAttendance,
        details,
      ];

  Map<String, dynamic> toJson() {
    return {
      'totalSessions': totalSessions,
      'totalStudents': totalStudents,
      'totalPresent': totalPresent,
      'totalAbsent': totalAbsent,
      'attendanceRate': attendanceRate,
      'studentAttendance': studentAttendance,
      'dailyAttendance': dailyAttendance,
      'details': details,
    };
  }

  factory AttendanceReportData.fromJson(Map<String, dynamic> json) {
    return AttendanceReportData(
      totalSessions: json['totalSessions'] as int,
      totalStudents: json['totalStudents'] as int,
      totalPresent: json['totalPresent'] as int,
      totalAbsent: json['totalAbsent'] as int,
      attendanceRate: (json['attendanceRate'] as num).toDouble(),
      studentAttendance: Map<String, int>.from(json['studentAttendance']),
      dailyAttendance: Map<String, int>.from(json['dailyAttendance']),
      details: List<Map<String, dynamic>>.from(json['details']),
    );
  }
}

class PaymentReportData extends Equatable {
  final double totalAmount;
  final double totalPaid;
  final double totalPending;
  final double totalCancelled;
  final int totalPayments;
  final int paidCount;
  final int pendingCount;
  final int cancelledCount;
  final Map<String, double> studentPayments;
  final Map<String, double> dailyPayments;
  final List<Map<String, dynamic>> details;

  const PaymentReportData({
    required this.totalAmount,
    required this.totalPaid,
    required this.totalPending,
    required this.totalCancelled,
    required this.totalPayments,
    required this.paidCount,
    required this.pendingCount,
    required this.cancelledCount,
    required this.studentPayments,
    required this.dailyPayments,
    required this.details,
  });

  @override
  List<Object?> get props => [
        totalAmount,
        totalPaid,
        totalPending,
        totalCancelled,
        totalPayments,
        paidCount,
        pendingCount,
        cancelledCount,
        studentPayments,
        dailyPayments,
        details,
      ];

  Map<String, dynamic> toJson() {
    return {
      'totalAmount': totalAmount,
      'totalPaid': totalPaid,
      'totalPending': totalPending,
      'totalCancelled': totalCancelled,
      'totalPayments': totalPayments,
      'paidCount': paidCount,
      'pendingCount': pendingCount,
      'cancelledCount': cancelledCount,
      'studentPayments': studentPayments,
      'dailyPayments': dailyPayments,
      'details': details,
    };
  }

  factory PaymentReportData.fromJson(Map<String, dynamic> json) {
    return PaymentReportData(
      totalAmount: (json['totalAmount'] as num).toDouble(),
      totalPaid: (json['totalPaid'] as num).toDouble(),
      totalPending: (json['totalPending'] as num).toDouble(),
      totalCancelled: (json['totalCancelled'] as num).toDouble(),
      totalPayments: json['totalPayments'] as int,
      paidCount: json['paidCount'] as int,
      pendingCount: json['pendingCount'] as int,
      cancelledCount: json['cancelledCount'] as int,
      studentPayments: Map<String, double>.from(json['studentPayments']),
      dailyPayments: Map<String, double>.from(json['dailyPayments']),
      details: List<Map<String, dynamic>>.from(json['details']),
    );
  }
}

class HomeworkReportData extends Equatable {
  final int totalHomework;
  final int totalSubmissions;
  final int completedCount;
  final int pendingCount;
  final double completionRate;
  final Map<String, int> studentCompletion;
  final Map<String, double> averageScores;
  final List<Map<String, dynamic>> details;

  const HomeworkReportData({
    required this.totalHomework,
    required this.totalSubmissions,
    required this.completedCount,
    required this.pendingCount,
    required this.completionRate,
    required this.studentCompletion,
    required this.averageScores,
    required this.details,
  });

  @override
  List<Object?> get props => [
        totalHomework,
        totalSubmissions,
        completedCount,
        pendingCount,
        completionRate,
        studentCompletion,
        averageScores,
        details,
      ];

  Map<String, dynamic> toJson() {
    return {
      'totalHomework': totalHomework,
      'totalSubmissions': totalSubmissions,
      'completedCount': completedCount,
      'pendingCount': pendingCount,
      'completionRate': completionRate,
      'studentCompletion': studentCompletion,
      'averageScores': averageScores,
      'details': details,
    };
  }

  factory HomeworkReportData.fromJson(Map<String, dynamic> json) {
    return HomeworkReportData(
      totalHomework: json['totalHomework'] as int,
      totalSubmissions: json['totalSubmissions'] as int,
      completedCount: json['completedCount'] as int,
      pendingCount: json['pendingCount'] as int,
      completionRate: (json['completionRate'] as num).toDouble(),
      studentCompletion: Map<String, int>.from(json['studentCompletion']),
      averageScores: Map<String, double>.from(json['averageScores']),
      details: List<Map<String, dynamic>>.from(json['details']),
    );
  }
}
