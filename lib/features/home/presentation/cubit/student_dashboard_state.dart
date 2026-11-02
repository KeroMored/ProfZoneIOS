import 'package:equatable/equatable.dart';

import '../../data/models/dashboard_stats_model.dart';
import '../../data/models/student_dashboard_model.dart';

abstract class StudentDashboardState extends Equatable {
  @override
  List<Object?> get props => [];
}

class StudentDashboardInitial extends StudentDashboardState {}

class StudentDashboardLoading extends StudentDashboardState {}

class StudentDashboardLoaded extends StudentDashboardState {
  final List<TeacherCard> teachers;
  final List<StudentUpcomingClass> upcomingClasses;
  final List<StudentAttendanceRecord> recentAttendance;
  final List<StudentHomework> recentHomework;
  final PaymentSummary paymentSummary;
  final List<Advertisement> advertisements;

  StudentDashboardLoaded({
    required this.teachers,
    required this.upcomingClasses,
    required this.recentAttendance,
    required this.recentHomework,
    required this.paymentSummary,
    required this.advertisements,
  });

  @override
  List<Object?> get props => [
        teachers,
        upcomingClasses,
        recentAttendance,
        recentHomework,
        paymentSummary,
        advertisements,
      ];
}

class StudentDashboardError extends StudentDashboardState {
  final String message;

  StudentDashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
