import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Group Status Enum
enum GroupStatus {
  active,
  archived,
}

/// Group Model with Relations
/// Relations: teacher (1-to-many), students (many-to-many)
class GroupModel extends Equatable {
  final String id;
  final String name; // e.g., "3 إعدادي الخميس 4.5 م"
  final String teacherId; // Relation to teacher
  final String grade; // e.g., "الصف الثالث الإعدادي"
  final String subject; // e.g., "رياضيات"
  final String dayOfWeek; // e.g., "الخميس"
  final String time; // e.g., "4:30 م"
  final String? description; // Optional description
  final List<String> studentIds; // Relation to students (many-to-many)
  final double pricePerMonth;
  final bool isActive;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Stats (cached for performance)
  final int totalStudents;
  final int totalSessions;
  final double attendanceRate;
  final int studentCount;
  final int homeworkCount;
  final double totalRevenue;
  final double homeworkCompletionRate;

  const GroupModel({
    required this.id,
    required this.name,
    required this.teacherId,
    required this.grade,
    required this.subject,
    required this.dayOfWeek,
    required this.time,
    this.description,
    this.studentIds = const [],
    required this.pricePerMonth,
    this.isActive = true,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
    this.totalStudents = 0,
    this.totalSessions = 0,
    this.attendanceRate = 0.0,
    this.studentCount = 0,
    this.homeworkCount = 0,
    this.totalRevenue = 0.0,
    this.homeworkCompletionRate = 0.0,
  });

  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupModel(
      id: doc.id,
      name: data['name'] as String,
      teacherId: data['teacherId'] as String,
      grade: data['grade'] as String,
      subject: data['subject'] as String,
      dayOfWeek: data['dayOfWeek'] as String,
      time: data['time'] as String,
      description: data['description'] as String?,
      studentIds: List<String>.from(data['studentIds'] ?? []),
      pricePerMonth: (data['pricePerMonth'] as num).toDouble(),
      isActive: data['isActive'] as bool? ?? true,
      isArchived: data['isArchived'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      totalStudents: data['totalStudents'] as int? ?? 0,
      totalSessions: data['totalSessions'] as int? ?? 0,
      attendanceRate: (data['attendanceRate'] as num?)?.toDouble() ?? 0.0,
      studentCount: data['studentCount'] as int? ?? 0,
      homeworkCount: data['homeworkCount'] as int? ?? 0,
      totalRevenue: (data['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      homeworkCompletionRate: (data['homeworkCompletionRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'teacherId': teacherId,
      'grade': grade,
      'subject': subject,
      'dayOfWeek': dayOfWeek,
      'time': time,
      'description': description,
      'studentIds': studentIds,
      'pricePerMonth': pricePerMonth,
      'isActive': isActive,
      'isArchived': isArchived,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'totalStudents': totalStudents,
      'totalSessions': totalSessions,
      'attendanceRate': attendanceRate,
      'studentCount': studentCount,
      'homeworkCount': homeworkCount,
      'totalRevenue': totalRevenue,
      'homeworkCompletionRate': homeworkCompletionRate,
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        teacherId,
        grade,
        subject,
        dayOfWeek,
        time,
        description,
        studentIds,
        pricePerMonth,
        isActive,
        isArchived,
        createdAt,
        updatedAt,
        totalStudents,
        totalSessions,
        attendanceRate,
        studentCount,
        homeworkCount,
        totalRevenue,
        homeworkCompletionRate,
      ];

  GroupModel copyWith({
    String? id,
    String? name,
    String? teacherId,
    String? grade,
    String? subject,
    String? dayOfWeek,
    String? time,
    String? description,
    List<String>? studentIds,
    double? pricePerMonth,
    bool? isActive,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalStudents,
    int? totalSessions,
    double? attendanceRate,
    int? studentCount,
    int? homeworkCount,
    double? totalRevenue,
    double? homeworkCompletionRate,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      teacherId: teacherId ?? this.teacherId,
      grade: grade ?? this.grade,
      subject: subject ?? this.subject,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      time: time ?? this.time,
      description: description ?? this.description,
      studentIds: studentIds ?? this.studentIds,
      pricePerMonth: pricePerMonth ?? this.pricePerMonth,
      isActive: isActive ?? this.isActive,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalStudents: totalStudents ?? this.totalStudents,
      totalSessions: totalSessions ?? this.totalSessions,
      attendanceRate: attendanceRate ?? this.attendanceRate,
      studentCount: studentCount ?? this.studentCount,
      homeworkCount: homeworkCount ?? this.homeworkCount,
      totalRevenue: totalRevenue ?? this.totalRevenue,
      homeworkCompletionRate: homeworkCompletionRate ?? this.homeworkCompletionRate,
    );
  }
}
