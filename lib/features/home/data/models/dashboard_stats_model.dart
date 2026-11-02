import 'package:equatable/equatable.dart';

class DashboardStatsModel extends Equatable {
  final int totalStudents;
  final int totalGroups;
  final int todayAttendance;
  final int pendingPayments;
  final int pendingHomework;
  final int totalSessions;
  final double monthlyRevenue;
  final double attendanceRate;

  const DashboardStatsModel({
    this.totalStudents = 0,
    this.totalGroups = 0,
    this.todayAttendance = 0,
    this.pendingPayments = 0,
    this.pendingHomework = 0,
    this.totalSessions = 0,
    this.monthlyRevenue = 0.0,
    this.attendanceRate = 0.0,
  });

  factory DashboardStatsModel.fromFirestore(Map<String, dynamic> json) {
    return DashboardStatsModel(
      totalStudents: json['totalStudents'] as int? ?? 0,
      totalGroups: json['totalGroups'] as int? ?? 0,
      todayAttendance: json['todayAttendance'] as int? ?? 0,
      pendingPayments: json['pendingPayments'] as int? ?? 0,
      pendingHomework: json['pendingHomework'] as int? ?? 0,
      totalSessions: json['totalSessions'] as int? ?? 0,
      monthlyRevenue: (json['monthlyRevenue'] as num?)?.toDouble() ?? 0.0,
      attendanceRate: (json['attendanceRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'totalStudents': totalStudents,
      'totalGroups': totalGroups,
      'todayAttendance': todayAttendance,
      'pendingPayments': pendingPayments,
      'pendingHomework': pendingHomework,
      'totalSessions': totalSessions,
      'monthlyRevenue': monthlyRevenue,
      'attendanceRate': attendanceRate,
    };
  }

  @override
  List<Object?> get props => [
        totalStudents,
        totalGroups,
        todayAttendance,
        pendingPayments,
        pendingHomework,
        totalSessions,
        monthlyRevenue,
        attendanceRate,
      ];
}

class RecentActivity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String type;
  final DateTime timestamp;
  final String? iconName;

  const RecentActivity({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.timestamp,
    this.iconName,
  });

  factory RecentActivity.fromFirestore(Map<String, dynamic> json) {
    return RecentActivity(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      type: json['type'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      iconName: json['iconName'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, title, description, type, timestamp, iconName];
}

class UpcomingClass extends Equatable {
  final String id;
  final String groupName;
  final String subject;
  final DateTime startTime;
  final DateTime endTime;
  final String location;
  final int studentsCount;

  const UpcomingClass({
    required this.id,
    required this.groupName,
    required this.subject,
    required this.startTime,
    required this.endTime,
    required this.location,
    this.studentsCount = 0,
  });

  factory UpcomingClass.fromFirestore(Map<String, dynamic> json) {
    return UpcomingClass(
      id: json['id'] as String,
      groupName: json['groupName'] as String,
      subject: json['subject'] as String,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      location: json['location'] as String,
      studentsCount: json['studentsCount'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        groupName,
        subject,
        startTime,
        endTime,
        location,
        studentsCount,
      ];
}

class Advertisement extends Equatable {
  final String id;
  final String title;
  final String? description;
  final String? imageUrl;
  final String? actionUrl;
  final DateTime createdAt;

  const Advertisement({
    required this.id,
    required this.title,
    this.description,
    this.imageUrl,
    this.actionUrl,
    required this.createdAt,
  });

  factory Advertisement.fromFirestore(Map<String, dynamic> json) {
    return Advertisement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      actionUrl: json['actionUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  List<Object?> get props => [id, title, description, imageUrl, actionUrl, createdAt];
}
