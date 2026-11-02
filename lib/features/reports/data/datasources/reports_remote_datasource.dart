import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/report_model.dart';

abstract class ReportsRemoteDataSource {
  Future<AttendanceReportData> generateAttendanceReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<PaymentReportData> generatePaymentReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<HomeworkReportData> generateHomeworkReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  });

  Future<ReportModel> saveReport(ReportModel report);
  Future<List<ReportModel>> getReports(String teacherId);
  Future<void> deleteReport(String id);
}

class ReportsRemoteDataSourceImpl implements ReportsRemoteDataSource {
  final FirebaseFirestore firestore;

  ReportsRemoteDataSourceImpl({required this.firestore});

  @override
  Future<AttendanceReportData> generateAttendanceReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    try {
      Query query = firestore
          .collection('attendance_sessions')
          .where('teacherId', isEqualTo: teacherId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate));

      if (groupId != null) {
        query = query.where('groupId', isEqualTo: groupId);
      }

      final sessionsSnapshot = await query.get();
      final sessions = sessionsSnapshot.docs;

      int totalSessions = sessions.length;
      int totalPresent = 0;
      int totalAbsent = 0;
      Map<String, int> studentAttendance = {};
      Map<String, int> dailyAttendance = {};
      List<Map<String, dynamic>> details = [];
      Set<String> allStudents = {};

      for (var sessionDoc in sessions) {
        final sessionData = sessionDoc.data() as Map<String, dynamic>;
        final date = (sessionData['date'] as Timestamp).toDate();
        final dateKey = date.toIso8601String().split('T')[0];

        final recordsSnapshot = await firestore
            .collection('attendance_records')
            .where('sessionId', isEqualTo: sessionDoc.id)
            .get();

        int sessionPresent = 0;
        int sessionAbsent = 0;

        for (var record in recordsSnapshot.docs) {
          final recordData = record.data();
          final status = recordData['status'] as String;
          final studentId = recordData['studentId'] as String;
          final studentName = recordData['studentName'] as String;

          allStudents.add(studentId);

          if (status == 'present') {
            totalPresent++;
            sessionPresent++;
            studentAttendance[studentName] =
                (studentAttendance[studentName] ?? 0) + 1;
          } else {
            totalAbsent++;
            sessionAbsent++;
          }
        }

        dailyAttendance[dateKey] = (dailyAttendance[dateKey] ?? 0) + sessionPresent;

        details.add({
          'date': date,
          'groupName': sessionData['groupName'] ?? '',
          'present': sessionPresent,
          'absent': sessionAbsent,
        });
      }

      final attendanceRate = totalPresent + totalAbsent > 0
          ? (totalPresent / (totalPresent + totalAbsent)) * 100
          : 0.0;

      return AttendanceReportData(
        totalSessions: totalSessions,
        totalStudents: allStudents.length,
        totalPresent: totalPresent,
        totalAbsent: totalAbsent,
        attendanceRate: attendanceRate,
        studentAttendance: studentAttendance,
        dailyAttendance: dailyAttendance,
        details: details,
      );
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<PaymentReportData> generatePaymentReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    try {
      Query query = firestore
          .collection('payments')
          .where('teacherId', isEqualTo: teacherId)
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));

      if (groupId != null) {
        query = query.where('groupId', isEqualTo: groupId);
      }

      if (studentId != null) {
        query = query.where('studentId', isEqualTo: studentId);
      }

      final snapshot = await query.get();

      double totalAmount = 0;
      double totalPaid = 0;
      double totalPending = 0;
      double totalCancelled = 0;
      int totalPayments = snapshot.docs.length;
      int paidCount = 0;
      int pendingCount = 0;
      int cancelledCount = 0;
      Map<String, double> studentPayments = {};
      Map<String, double> dailyPayments = {};
      List<Map<String, dynamic>> details = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final amount = (data['amount'] as num).toDouble();
        final status = data['status'] as String;
        final studentName = data['studentName'] as String;
        final date = (data['createdAt'] as Timestamp).toDate();
        final dateKey = date.toIso8601String().split('T')[0];

        totalAmount += amount;

        switch (status) {
          case 'paid':
            totalPaid += amount;
            paidCount++;
            studentPayments[studentName] =
                (studentPayments[studentName] ?? 0) + amount;
            dailyPayments[dateKey] = (dailyPayments[dateKey] ?? 0) + amount;
            break;
          case 'pending':
            totalPending += amount;
            pendingCount++;
            break;
          case 'cancelled':
            totalCancelled += amount;
            cancelledCount++;
            break;
        }

        details.add({
          'studentName': studentName,
          'title': data['title'],
          'amount': amount,
          'status': status,
          'date': date,
        });
      }

      return PaymentReportData(
        totalAmount: totalAmount,
        totalPaid: totalPaid,
        totalPending: totalPending,
        totalCancelled: totalCancelled,
        totalPayments: totalPayments,
        paidCount: paidCount,
        pendingCount: pendingCount,
        cancelledCount: cancelledCount,
        studentPayments: studentPayments,
        dailyPayments: dailyPayments,
        details: details,
      );
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<HomeworkReportData> generateHomeworkReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    try {
      Query query = firestore
          .collection('homework')
          .where('teacherId', isEqualTo: teacherId)
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));

      final homeworkSnapshot = await query.get();

      int totalHomework = homeworkSnapshot.docs.length;
      int totalSubmissions = 0;
      int completedCount = 0;
      int pendingCount = 0;
      Map<String, int> studentCompletion = {};
      Map<String, double> averageScores = {};
      List<Map<String, dynamic>> details = [];

      for (var hwDoc in homeworkSnapshot.docs) {
        final hwData = hwDoc.data() as Map<String, dynamic>;

        final submissionsSnapshot = await firestore
            .collection('homework_submissions')
            .where('homeworkId', isEqualTo: hwDoc.id)
            .get();

        totalSubmissions += submissionsSnapshot.docs.length;

        int hwCompleted = 0;
        int hwPending = 0;
        double totalScore = 0;
        int scoredSubmissions = 0;

        for (var subDoc in submissionsSnapshot.docs) {
          final subData = subDoc.data();
          final status = subData['status'] as String;
          final studentName = subData['studentName'] as String;

          if (status == 'completed' || status == 'reviewed') {
            completedCount++;
            hwCompleted++;
            studentCompletion[studentName] =
                (studentCompletion[studentName] ?? 0) + 1;

            if (status == 'reviewed' && subData['score'] != null) {
              final score = (subData['score'] as num).toDouble();
              totalScore += score;
              scoredSubmissions++;
            }
          } else {
            pendingCount++;
            hwPending++;
          }
        }

        final avgScore = scoredSubmissions > 0 ? totalScore / scoredSubmissions : 0.0;

        details.add({
          'title': hwData['title'],
          'deadline': (hwData['deadline'] as Timestamp).toDate(),
          'totalSubmissions': submissionsSnapshot.docs.length,
          'completed': hwCompleted,
          'pending': hwPending,
          'averageScore': avgScore,
        });
      }

      final completionRate = totalSubmissions > 0
          ? (completedCount / totalSubmissions) * 100
          : 0.0;

      return HomeworkReportData(
        totalHomework: totalHomework,
        totalSubmissions: totalSubmissions,
        completedCount: completedCount,
        pendingCount: pendingCount,
        completionRate: completionRate,
        studentCompletion: studentCompletion,
        averageScores: averageScores,
        details: details,
      );
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<ReportModel> saveReport(ReportModel report) async {
    try {
      await firestore.collection('reports').doc(report.id).set(report.toJson());
      return report;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<ReportModel>> getReports(String teacherId) async {
    try {
      final snapshot = await firestore
          .collection('reports')
          .where('teacherId', isEqualTo: teacherId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => ReportModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> deleteReport(String id) async {
    try {
      await firestore.collection('reports').doc(id).delete();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}
