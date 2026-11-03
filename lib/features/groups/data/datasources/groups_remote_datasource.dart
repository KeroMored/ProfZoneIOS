// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/group_model.dart';

abstract class GroupsRemoteDataSource {
  Future<(List<GroupModel>, DocumentSnapshot?)> getGroups({
    required String teacherId,
    String? grade,
    GroupStatus? status,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });
  Future<List<GroupModel>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  });
  Future<GroupModel> getGroupById(String groupId);
  Future<GroupModel> createGroup({
    required String teacherId,
    required String name,
    required String grade,
    String? description,
  });
  Future<GroupModel> createGroupWithDetails({
    required String teacherId,
    required String name,
    required String grade,
    required String dayOfWeek,
    required String time,
    String? description,
  });
  Future<void> updateGroup(String groupId, Map<String, dynamic> updates);
  Future<void> deleteGroup(String groupId);
  Future<void> archiveGroup(String groupId);
  Future<void> unarchiveGroup(String groupId);
  Future<List<String>> getGrades(String teacherId);
  Future<int> getGroupStudentCount(String groupId);
  Future<Map<String, dynamic>> getGroupStatistics(String groupId);
}

class GroupsRemoteDataSourceImpl implements GroupsRemoteDataSource {
  final FirebaseFirestore firestore;
  final Uuid uuid;

  GroupsRemoteDataSourceImpl({
    required this.firestore,
    required this.uuid,
  });

  @override
  Future<(List<GroupModel>, DocumentSnapshot?)> getGroups({
    required String teacherId,
    String? grade,
    GroupStatus? status,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      print('🔍 Loading groups - teacherId: $teacherId, grade: $grade, status: $status');
      
      // نبني الـ query على حسب الحاجة
      Query query = firestore
          .collection('groups')
          .where('teacherId', isEqualTo: teacherId);

      // لو في grade محدد
      if (grade != null && grade.isNotEmpty) {
        query = query.where('grade', isEqualTo: grade);
      }

      // لو في status محدد
      if (status != null) {
        query = query.where('isArchived', isEqualTo: status == GroupStatus.archived);
      } else {
        // لو مفيش status، نجيب النشطة بس (default behavior)
        query = query.where('isArchived', isEqualTo: false);
      }

      // ترتيب حسب تاريخ الإنشاء
      query = query.orderBy('createdAt', descending: true);

      // Pagination
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      // الحد الأقصى
      query = query.limit(limit);

      print('📡 Executing Firestore query...');
      final snapshot = await query.get(const GetOptions(source: Source.serverAndCache));
      print('✅ Query completed - found ${snapshot.docs.length} groups');
      
      final groups = snapshot.docs.map((doc) => GroupModel.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;

      return (groups, lastDoc);
    } catch (e) {
      print('❌ Error in getGroups: $e');
      rethrow;
    }
  }

  @override
  Future<List<GroupModel>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  }) async {
    try {
      print('🔍 Fetching today groups: teacher=$teacherId, day=$dayOfWeek');
      
      // Simplified query - only filter by teacherId and dayOfWeek
      // Use GetOptions to prefer server data (reduce cache issues)
      final snapshot = await firestore
          .collection('groups')
          .where('teacherId', isEqualTo: teacherId)
          .where('dayOfWeek', isEqualTo: dayOfWeek)
          .get(const GetOptions(source: Source.serverAndCache));

      print('📦 Found ${snapshot.docs.length} groups for today');
      
      // Filter active and non-archived groups in code and sort by time
      final groups = snapshot.docs
          .map((doc) => GroupModel.fromFirestore(doc))
          .where((group) => group.isActive && !group.isArchived)
          .toList();
      
      // Sort by time manually (assuming format like "4:30 م" or "10:00 ص")
      groups.sort((a, b) {
        try {
          final timeA = _parseArabicTime(a.time);
          final timeB = _parseArabicTime(b.time);
          return timeA.compareTo(timeB);
        } catch (e) {
          // If parsing fails, keep original order
          return 0;
        }
      });
      
      print('✅ Filtered to ${groups.length} active groups (sorted by time)');
      
      return groups;
    } catch (e) {
      print('❌ Error fetching today groups: $e');
      rethrow;
    }
  }

  // Helper to parse Arabic time format "4:30 م" or "10:00 ص" to comparable integer
  int _parseArabicTime(String time) {
    try {
      // Remove extra spaces
      time = time.trim();
      
      // Split time and period (AM/PM in Arabic)
      final parts = time.split(' ');
      if (parts.length < 2) return 0;
      
      final timePart = parts[0];
      final period = parts[1]; // "ص" (AM) or "م" (PM)
      
      // Split hours and minutes
      final timeParts = timePart.split(':');
      if (timeParts.length < 2) return 0;
      
      int hours = int.tryParse(timeParts[0]) ?? 0;
      final minutes = int.tryParse(timeParts[1]) ?? 0;
      
      // Convert to 24-hour format
      if (period == 'م' && hours != 12) {
        hours += 12; // PM
      } else if (period == 'ص' && hours == 12) {
        hours = 0; // Midnight
      }
      
      // Return as minutes since midnight for easy comparison
      return hours * 60 + minutes;
    } catch (e) {
      return 0;
    }
  }

  @override
  Future<GroupModel> getGroupById(String groupId) async {
    try {
      final doc = await firestore.collection('groups').doc(groupId).get();

      if (!doc.exists) {
        throw Exception('Group not found');
      }

      return GroupModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<GroupModel> createGroup({
    required String teacherId,
    required String name,
    required String grade,
    String? description,
  }) async {
    try {
      final groupId = uuid.v4();
      final now = DateTime.now();

      final group = GroupModel(
        id: groupId,
        teacherId: teacherId,
        name: name,
        grade: grade,
        subject: '', // Default empty, should be passed from UI
        dayOfWeek: '', // Default empty, should be passed from UI
        time: '', // Default empty, should be passed from UI
        description: description,
        pricePerMonth: 0.0, // Default, should be passed from UI
        createdAt: now,
        updatedAt: now,
      );

      await firestore.collection('groups').doc(groupId).set(
            group.toFirestore(),
          );

      return group;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<GroupModel> createGroupWithDetails({
    required String teacherId,
    required String name,
    required String grade,
    required String dayOfWeek,
    required String time,
    String? description,
  }) async {
    try {
      final groupId = uuid.v4();
      final now = DateTime.now();

      final group = GroupModel(
        id: groupId,
        teacherId: teacherId,
        name: name,
        grade: grade,
        subject: 'رياضيات', // Default, can be configured later
        dayOfWeek: dayOfWeek,
        time: time,
        description: description,
        pricePerMonth: 0.0, // Default, should be passed from UI
        createdAt: now,
        updatedAt: now,
      );

      await firestore.collection('groups').doc(groupId).set(
            group.toFirestore(),
          );

      return group;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateGroup(String groupId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await firestore.collection('groups').doc(groupId).update(updates);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    try {
      // Check if group has students
      final studentCount = await getGroupStudentCount(groupId);
      if (studentCount > 0) {
        throw Exception(
          'Cannot delete group with students. Please move students first.',
        );
      }

      await firestore.collection('groups').doc(groupId).delete();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> archiveGroup(String groupId) async {
    try {
      await firestore.collection('groups').doc(groupId).update({
        'isArchived': true,
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> unarchiveGroup(String groupId) async {
    try {
      await firestore.collection('groups').doc(groupId).update({
        'isArchived': false,
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<String>> getGrades(String teacherId) async {
    try {
      final snapshot = await firestore
          .collection('groups')
          .where('teacherId', isEqualTo: teacherId)
          .get();

      final grades = <String>{};
      for (final doc in snapshot.docs) {
        final grade = doc.data()['grade'] as String?;
        if (grade != null && grade.isNotEmpty) {
          grades.add(grade);
        }
      }

      final gradeList = grades.toList()..sort();
      return gradeList;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<int> getGroupStudentCount(String groupId) async {
    try {
      final snapshot = await firestore
          .collection('teacher_student_links')
          .where('groupId', isEqualTo: groupId)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  @override
  Future<Map<String, dynamic>> getGroupStatistics(String groupId) async {
    try {
      // Get student links for this group
      final linksSnapshot = await firestore
          .collection('teacher_student_links')
          .where('groupId', isEqualTo: groupId)
          .where('isActive', isEqualTo: true)
          .get();

      if (linksSnapshot.docs.isEmpty) {
        return {
          'studentCount': 0,
          'attendanceRate': 0.0,
          'homeworkCompletionRate': 0.0,
          'totalRevenue': 0.0,
          'pendingPayments': 0.0,
        };
      }

      int totalAttendance = 0;
      int totalPresent = 0;
      int totalHomework = 0;
      int completedHomework = 0;
      double totalRevenue = 0.0;
      double pendingPayments = 0.0;

      for (final doc in linksSnapshot.docs) {
        final data = doc.data();

        // Attendance
        totalAttendance += (data['attendanceTotalSessions'] as int?) ?? 0;
        totalPresent += (data['attendancePresentCount'] as int?) ?? 0;

        // Homework
        totalHomework += (data['homeworkTotalCount'] as int?) ?? 0;
        completedHomework += (data['homeworkCompletedCount'] as int?) ?? 0;

        // Payments
        totalRevenue += (data['paymentTotalPaid'] as num?)?.toDouble() ?? 0.0;
        pendingPayments +=
            (data['paymentPendingAmount'] as num?)?.toDouble() ?? 0.0;
      }

      final attendanceRate =
          totalAttendance > 0 ? (totalPresent / totalAttendance) * 100 : 0.0;
      final homeworkCompletionRate = totalHomework > 0
          ? (completedHomework / totalHomework) * 100
          : 0.0;

      return {
        'studentCount': linksSnapshot.docs.length,
        'attendanceRate': attendanceRate,
        'homeworkCompletionRate': homeworkCompletionRate,
        'totalRevenue': totalRevenue,
        'pendingPayments': pendingPayments,
      };
    } catch (e) {
      return {
        'studentCount': 0,
        'attendanceRate': 0.0,
        'homeworkCompletionRate': 0.0,
        'totalRevenue': 0.0,
        'pendingPayments': 0.0,
      };
    }
  }
}
