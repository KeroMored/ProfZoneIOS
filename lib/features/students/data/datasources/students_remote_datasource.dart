import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/student_model.dart';

abstract class StudentsRemoteDataSource {
  Future<PaginatedStudents> getStudents({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? startAfter,
    String? searchQuery,
    StudentStatus? statusFilter,
    String? gradeFilter,
  });

  Future<StudentModel?> getStudentByCode(String studentCode);

  Future<StudentModel?> getStudentByPhone(String phone);

  Future<StudentModel> createStudent(StudentModel student);

  Future<void> updateStudent(StudentModel student);

  Future<void> archiveStudent(String studentId);

  Future<void> deleteStudent(String studentId);

  Future<void> linkStudentToTeacher({
    required String teacherId,
    required String studentId,
    required String groupId,
  });

  Future<void> unlinkStudentFromTeacher({
    required String teacherId,
    required String studentId,
  });

  Future<bool> isStudentLinkedToTeacher({
    required String teacherId,
    required String studentId,
  });

  Future<String> generateStudentCode();

  Future<int> getTotalStudentsCount(String teacherId);

  Future<void> updateAttendanceStats({
    required String teacherId,
    required String studentId,
    required String status,
    required bool isIncrement,
  });

  Future<void> updateHomeworkStats({
    required String teacherId,
    required String studentId,
    required String action,
  });

  Future<void> updatePaymentStats({
    required String teacherId,
    required String studentId,
    required double amount,
    required bool isPaid,
  });
}

class StudentsRemoteDataSourceImpl implements StudentsRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  StudentsRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<PaginatedStudents> getStudents({
    required String teacherId,
    int limit = 20,
    DocumentSnapshot? startAfter,
    String? searchQuery,
    StudentStatus? statusFilter,
    String? gradeFilter,
  }) async {
    try {
      // صفحة واحدة من الروابط: 20 رابط بس، مش كل روابط المدرس زي الأول.
      // (قبل كده كان بيقرا كل الروابط مع كل صفحة، وبعدها whereIn بأكتر من
      // 30 معرّف — وفايربيز بيرفض أكتر من 30.)
      var linksQuery = firestore
          .collection('teacher_students')
          .where('teacherId', isEqualTo: teacherId)
          .where('isActive', isEqualTo: true)
          .limit(limit);

      if (startAfter != null) {
        linksQuery = linksQuery.startAfterDocument(startAfter);
      }

      var linksSnapshot = await linksQuery.get();
      final students = <StudentModel>[];
      var pagesTried = 0;

      // الفلتر (الحالة/الصف) بيتطبق على الطلاب، فممكن صفحة كاملة تطلع فاضية
      // وفيه صفحات بعدها فيها نتايج. بنكمل لحد 5 صفحات بدل ما نقول «مفيش
      // نتايج» واحنا لسه في أول صفحة.
      while (pagesTried < 5) {
        pagesTried++;

        final studentIds = linksSnapshot.docs
            .map((doc) => doc.data()['studentId'])
            .whereType<String>()
            .toList();

        if (studentIds.isNotEmpty) {
          // استعلام واحد للطلاب بتوع الصفحة (20 معرّف = أقل من حد الـ30)
          var query = firestore
              .collection('students')
              .where(FieldPath.documentId, whereIn: studentIds);

          if (statusFilter != null) {
            query = query.where('status', isEqualTo: statusFilter.name);
          }

          if (gradeFilter != null && gradeFilter.isNotEmpty) {
            query = query.where('grade', isEqualTo: gradeFilter);
          }

          final snapshot = await query.get();
          students.addAll(
            snapshot.docs.map((doc) => StudentModel.fromFirestore(doc)),
          );
        }

        final linksExhausted = linksSnapshot.docs.length < limit;
        if (students.isNotEmpty || linksExhausted || linksSnapshot.docs.isEmpty) {
          break;
        }

        linksQuery = firestore
            .collection('teacher_students')
            .where('teacherId', isEqualTo: teacherId)
            .where('isActive', isEqualTo: true)
            .limit(limit)
            .startAfterDocument(linksSnapshot.docs.last);
        linksSnapshot = await linksQuery.get();
      }

      // بنرتّب الصفحة بالاسم: الترتيب بالتاريخ محتاج orderBy على استعلام
      // الـwhereIn، وأي ترتيب مع فلترين محتاج composite index جديد.
      students.sort((a, b) => a.name.compareTo(b.name));

      // hasMore من صفحة الروابط، مش من صفحة الطلاب.
      final hasMore = linksSnapshot.docs.length == limit;

      return PaginatedStudents(
        students: students,
        lastDocument: hasMore ? linksSnapshot.docs.last : null,
        hasMore: hasMore,
        total: startAfter == null ? await getTotalStudentsCount(teacherId) : 0,
      );
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<StudentModel?> getStudentByCode(String studentCode) async {
    try {
      final snapshot = await firestore
          .collection('students')
          .where('studentCode', isEqualTo: studentCode)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return StudentModel.fromFirestore(snapshot.docs.first);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<StudentModel?> getStudentByPhone(String phone) async {
    try {
      final snapshot = await firestore
          .collection('students')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return StudentModel.fromFirestore(snapshot.docs.first);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<StudentModel> createStudent(StudentModel student) async {
    try {
      // ✅ Use studentCode as document ID - no need to get() after set()
      final docRef = firestore
          .collection('students')
          .doc(student.studentCode);
      
      await docRef.set(student.toFirestore());

      // ✅ Return the student directly (we just created it, no need to fetch)
      return student;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateStudent(StudentModel student) async {
    try {
      await firestore
          .collection('students')
          .doc(student.id)
          .update(student.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> archiveStudent(String studentId) async {
    try {
      await firestore.collection('students').doc(studentId).update({
        'status': StudentStatus.archived.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deleteStudent(String studentId) async {
    try {
      // Soft delete
      await firestore.collection('students').doc(studentId).update({
        'status': StudentStatus.deleted.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> linkStudentToTeacher({
    required String teacherId,
    required String studentId,
    required String groupId,
  }) async {
    try {
      // Get student, teacher, and group data for denormalization
      final studentDoc =
          await firestore.collection('students').doc(studentId).get();
      final teacherDoc =
          await firestore.collection('teachers').doc(teacherId).get();
      final groupDoc = await firestore.collection('groups').doc(groupId).get();

      if (!studentDoc.exists || !teacherDoc.exists || !groupDoc.exists) {
        throw ServerException('Required data not found');
      }

      final studentData = studentDoc.data()!;
      final teacherData = teacherDoc.data()!;
      final groupData = groupDoc.data()!;

      final link = TeacherStudentLink(
        id: '${teacherId}_$studentId',
        teacherId: teacherId,
        studentId: studentId,
        groupId: groupId,
        linkedAt: DateTime.now(),
        isActive: true,
        // Denormalized student data
        studentName: studentData['name'] as String,
        studentPhone: studentData['phone'] as String,
        studentGrade: studentData['grade'] as String,
        studentPhotoUrl: studentData['profilePhotoUrl'] as String?,
        // Denormalized teacher data
        teacherName: teacherData['name'] as String,
        subject: teacherData['subject'] as String? ?? '',
        // Denormalized group data
        groupName: groupData['name'] as String,
        // Initialize stats at zero
        totalSessions: 0,
        presentCount: 0,
        absentCount: 0,
        lateCount: 0,
        excusedCount: 0,
        attendanceRate: 0.0,
        totalHomework: 0,
        completedHomework: 0,
        pendingHomework: 0,
        overdueHomework: 0,
        totalPaid: 0.0,
        pendingPayments: 0.0,
        totalAmount: 0.0,
      );

      await firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId')
          .set(link.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> unlinkStudentFromTeacher({
    required String teacherId,
    required String studentId,
  }) async {
    try {
      await firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId')
          .update({
        'isActive': false,
        'unlinkedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<bool> isStudentLinkedToTeacher({
    required String teacherId,
    required String studentId,
  }) async {
    try {
      final doc = await firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId')
          .get();

      if (!doc.exists) return false;

      final data = doc.data()!;
      return data['isActive'] as bool? ?? false;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String> generateStudentCode() async {
    try {
      // Use Firestore counter to ensure uniqueness
      final counterRef = firestore.collection('counters').doc('studentCode');
      
      // Atomic increment using transaction
      final newCode = await firestore.runTransaction<String>((transaction) async {
        final counterDoc = await transaction.get(counterRef);
        
        int currentValue;
        if (!counterDoc.exists) {
          // Initialize counter starting from 100000 (6 digits)
          currentValue = 100000;
          transaction.set(counterRef, {
            'value': currentValue,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          // Increment existing counter
          currentValue = (counterDoc.data()?['value'] as int? ?? 100000);
          
          // Safety check: ensure we don't exceed 999999
          if (currentValue >= 999999) {
            throw Exception('تم استنفاد جميع أكواد الطلاب المتاحة (999,999)');
          }
          
          currentValue++;
          transaction.update(counterRef, {
            'value': currentValue,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
        
        return currentValue.toString();
      });
      
      return newCode;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<int> getTotalStudentsCount(String teacherId) async {
    try {
      final linksSnapshot = await firestore
          .collection('teacher_students')
          .where('teacherId', isEqualTo: teacherId)
          .where('isActive', isEqualTo: true)
          .count()
          .get();

      return linksSnapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  @override
  Future<void> updateAttendanceStats({
    required String teacherId,
    required String studentId,
    required String status,
    required bool isIncrement,
  }) async {
    try {
      final docRef = firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId');

      final doc = await docRef.get();
      if (!doc.exists) return;

      final data = doc.data()!;
      final currentTotal = data['totalSessions'] as int? ?? 0;
      final currentPresent = data['presentCount'] as int? ?? 0;
      final currentAbsent = data['absentCount'] as int? ?? 0;
      final currentLate = data['lateCount'] as int? ?? 0;
      final currentExcused = data['excusedCount'] as int? ?? 0;

      int newTotal = currentTotal;
      int newPresent = currentPresent;
      int newAbsent = currentAbsent;
      int newLate = currentLate;
      int newExcused = currentExcused;

      if (isIncrement) {
        newTotal++;
        switch (status.toLowerCase()) {
          case 'present':
            newPresent++;
            break;
          case 'absent':
            newAbsent++;
            break;
          case 'late':
            newLate++;
            break;
          case 'excused':
            newExcused++;
            break;
        }
      }

      final newRate = newTotal > 0 ? (newPresent / newTotal) * 100 : 0.0;

      await docRef.update({
        'totalSessions': newTotal,
        'presentCount': newPresent,
        'absentCount': newAbsent,
        'lateCount': newLate,
        'excusedCount': newExcused,
        'attendanceRate': newRate,
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateHomeworkStats({
    required String teacherId,
    required String studentId,
    required String action,
  }) async {
    try {
      final docRef = firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId');

      final doc = await docRef.get();
      if (!doc.exists) return;

      final data = doc.data()!;
      int total = data['totalHomework'] as int? ?? 0;
      int completed = data['completedHomework'] as int? ?? 0;
      int pending = data['pendingHomework'] as int? ?? 0;
      int overdue = data['overdueHomework'] as int? ?? 0;

      switch (action.toLowerCase()) {
        case 'assigned':
          total++;
          pending++;
          break;
        case 'completed':
          completed++;
          if (pending > 0) pending--;
          break;
        case 'overdue':
          overdue++;
          if (pending > 0) pending--;
          break;
      }

      await docRef.update({
        'totalHomework': total,
        'completedHomework': completed,
        'pendingHomework': pending,
        'overdueHomework': overdue,
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updatePaymentStats({
    required String teacherId,
    required String studentId,
    required double amount,
    required bool isPaid,
  }) async {
    try {
      final docRef = firestore
          .collection('teacher_students')
          .doc('${teacherId}_$studentId');

      final doc = await docRef.get();
      if (!doc.exists) return;

      final data = doc.data()!;
      double totalPaid = (data['totalPaid'] as num?)?.toDouble() ?? 0.0;
      double pending = (data['pendingPayments'] as num?)?.toDouble() ?? 0.0;
      double total = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;

      if (isPaid) {
        totalPaid += amount;
        if (pending >= amount) {
          pending -= amount;
        }
      } else {
        pending += amount;
        total += amount;
      }

      await docRef.update({
        'totalPaid': totalPaid,
        'pendingPayments': pending,
        'totalAmount': total,
      });
    } catch (e) {
      rethrow;
    }
  }
}
