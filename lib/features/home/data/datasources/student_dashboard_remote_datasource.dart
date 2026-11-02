import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/models/dashboard_stats_model.dart';
import '../models/student_dashboard_model.dart';

abstract class StudentDashboardRemoteDataSource {
  Future<List<TeacherCard>> getStudentTeachers(String studentId);
  Future<List<StudentUpcomingClass>> getUpcomingClasses(String studentId);
  Future<List<StudentAttendanceRecord>> getRecentAttendance(String studentId);
  Future<List<StudentHomework>> getRecentHomework(String studentId);
  Future<PaymentSummary> getPaymentSummary(String studentId);
  Future<List<Advertisement>> getAdvertisements();
}

class StudentDashboardRemoteDataSourceImpl
    implements StudentDashboardRemoteDataSource {
  final FirebaseFirestore firestore;

  StudentDashboardRemoteDataSourceImpl({required this.firestore});

  @override
  Future<List<TeacherCard>> getStudentTeachers(String studentId) async {
    try {
      final snapshot = await firestore
          .collection('teacher_students')
          .where('studentId', isEqualTo: studentId)
          .where('isActive', isEqualTo: true)
          .get();

      final teacherCards = <TeacherCard>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        teacherCards.add(TeacherCard.fromFirestore(data));
      }

      return teacherCards;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<StudentUpcomingClass>> getUpcomingClasses(
      String studentId) async {
    try {
      final now = DateTime.now();
      final snapshot = await firestore
          .collection('student_classes')
          .where('studentId', isEqualTo: studentId)
          .where('startTime', isGreaterThan: now.toIso8601String())
          .orderBy('startTime')
          .limit(5)
          .get();

      return snapshot.docs
          .map((doc) => StudentUpcomingClass.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<StudentAttendanceRecord>> getRecentAttendance(
      String studentId) async {
    try {
      final snapshot = await firestore
          .collection('attendance_records')
          .where('studentId', isEqualTo: studentId)
          .orderBy('date', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => StudentAttendanceRecord.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<StudentHomework>> getRecentHomework(String studentId) async {
    try {
      final snapshot = await firestore
          .collection('homework_submissions')
          .where('studentId', isEqualTo: studentId)
          .orderBy('dueDate', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => StudentHomework.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<PaymentSummary> getPaymentSummary(String studentId) async {
    try {
      final doc =
          await firestore.collection('payment_summaries').doc(studentId).get();

      if (doc.exists) {
        return PaymentSummary.fromFirestore(doc.data()!);
      }

      return const PaymentSummary();
    } catch (e) {
      return const PaymentSummary();
    }
  }

  @override
  Future<List<Advertisement>> getAdvertisements() async {
    try {
      final snapshot = await firestore
          .collection('advertisements')
          .where('isActive', isEqualTo: true)
          .where('targetAudience', whereIn: ['all', 'students'])
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      return snapshot.docs
          .map((doc) => Advertisement.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }
}
