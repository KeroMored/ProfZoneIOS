import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/logger.dart';
import '../../data/models/dashboard_stats_model.dart';
import '../../data/models/student_dashboard_model.dart';
import '../../data/repositories/student_dashboard_repository_impl.dart';
import 'student_dashboard_state.dart';

class StudentDashboardCubit extends Cubit<StudentDashboardState> {
  final StudentDashboardRepository repository;

  StudentDashboardCubit({required this.repository})
      : super(StudentDashboardInitial());

  Future<void> loadDashboard(String studentId) async {
    emit(StudentDashboardLoading());

    try {
      final results = await Future.wait([
        repository.getStudentTeachers(studentId),
        repository.getUpcomingClasses(studentId),
        repository.getRecentAttendance(studentId),
        repository.getRecentHomework(studentId),
        repository.getPaymentSummary(studentId),
        repository.getAdvertisements(),
      ]);

      final teachersResult = results[0] as ({
        List<TeacherCard>? teachers,
        dynamic failure
      });
      final classesResult = results[1] as ({
        List<StudentUpcomingClass>? classes,
        dynamic failure
      });
      final attendanceResult = results[2] as ({
        List<StudentAttendanceRecord>? records,
        dynamic failure
      });
      final homeworkResult = results[3] as ({
        List<StudentHomework>? homework,
        dynamic failure
      });
      final paymentResult = results[4] as ({
        PaymentSummary? summary,
        dynamic failure
      });
      final adsResult = results[5] as ({
        List<Advertisement>? ads,
        dynamic failure
      });

      if (teachersResult.failure != null) {
        emit(StudentDashboardError(teachersResult.failure.message));
        return;
      }

      emit(StudentDashboardLoaded(
        teachers: teachersResult.teachers ?? [],
        upcomingClasses: classesResult.classes ?? [],
        recentAttendance: attendanceResult.records ?? [],
        recentHomework: homeworkResult.homework ?? [],
        paymentSummary: paymentResult.summary ?? const PaymentSummary(),
        advertisements: adsResult.ads ?? [],
      ));
    } catch (e) {
      AppLogger.error('Failed to load student dashboard', e);
      emit(StudentDashboardError('Failed to load dashboard'));
    }
  }

  Future<void> refresh(String studentId) async {
    await loadDashboard(studentId);
  }
}
