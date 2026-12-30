import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum StudentGender { male, female }

enum StudentStatus { active, archived, deleted }

class StudentModel extends Equatable {
  final String id;
  final String name;
  final String phone;
  final String parentPhone;
  final String grade;
  final StudentGender gender;
  final DateTime? birthDate;
  final String? address;
  final String? school;
  final String studentCode;
  final String? qrCodeUrl;
  final String? profilePhotoUrl;
  final StudentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StudentModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.parentPhone,
    required this.grade,
    required this.gender,
    this.birthDate,
    this.address,
    this.school,
    required this.studentCode,
    this.qrCodeUrl,
    this.profilePhotoUrl,
    this.status = StudentStatus.active,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudentModel(
      id: doc.id,
      name: data['name'] as String,
      phone: data['phone'] as String,
      parentPhone: data['parentPhone'] as String,
      grade: data['grade'] as String,
      gender: _genderFromString(data['gender'] as String),
      birthDate: data['birthDate'] != null
          ? (data['birthDate'] as Timestamp).toDate()
          : null,
      address: data['address'] as String?,
      school: data['school'] as String?,
      studentCode: data['studentCode'] as String,
      qrCodeUrl: data['qrCodeUrl'] as String?,
      profilePhotoUrl: data['profilePhotoUrl'] as String?,
      status: _statusFromString(data['status'] as String? ?? 'active'),
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null 
          ? (data['updatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phone': phone,
      'parentPhone': parentPhone,
      'grade': grade,
      'gender': gender.name,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'address': address,
      'school': school,
      'studentCode': studentCode,
      'qrCodeUrl': qrCodeUrl,
      'profilePhotoUrl': profilePhotoUrl,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static StudentGender _genderFromString(String gender) {
    switch (gender.toLowerCase()) {
      case 'male':
        return StudentGender.male;
      case 'female':
        return StudentGender.female;
      default:
        return StudentGender.male;
    }
  }

  static StudentStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return StudentStatus.active;
      case 'archived':
        return StudentStatus.archived;
      case 'deleted':
        return StudentStatus.deleted;
      default:
        return StudentStatus.active;
    }
  }

  StudentModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? parentPhone,
    String? grade,
    StudentGender? gender,
    DateTime? birthDate,
    String? address,
    String? school,
    String? studentCode,
    String? qrCodeUrl,
    String? profilePhotoUrl,
    StudentStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      parentPhone: parentPhone ?? this.parentPhone,
      grade: grade ?? this.grade,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      school: school ?? this.school,
      studentCode: studentCode ?? this.studentCode,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        parentPhone,
        grade,
        gender,
        birthDate,
        address,
        school,
        studentCode,
        qrCodeUrl,
        profilePhotoUrl,
        status,
        createdAt,
        updatedAt,
      ];
}

class TeacherStudentLink extends Equatable {
  final String id;
  final String teacherId;
  final String studentId;
  final String groupId;
  final DateTime linkedAt;
  final bool isActive;

  // Denormalized student data
  final String studentName;
  final String studentPhone;
  final String studentGrade;
  final String? studentPhotoUrl;

  // Denormalized teacher data
  final String teacherName;
  final String subject;

  // Denormalized group data
  final String groupName;

  // Pre-calculated attendance stats
  final int totalSessions;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int excusedCount;
  final double attendanceRate;

  // Pre-calculated homework stats
  final int totalHomework;
  final int completedHomework;
  final int pendingHomework;
  final int overdueHomework;

  // Pre-calculated payment stats
  final double totalPaid;
  final double pendingPayments;
  final double totalAmount;

  // Teacher-specific notes
  final String? notes;
  final Map<String, dynamic>? customData;

  const TeacherStudentLink({
    required this.id,
    required this.teacherId,
    required this.studentId,
    required this.groupId,
    required this.linkedAt,
    this.isActive = true,
    required this.studentName,
    required this.studentPhone,
    required this.studentGrade,
    this.studentPhotoUrl,
    required this.teacherName,
    required this.subject,
    required this.groupName,
    this.totalSessions = 0,
    this.presentCount = 0,
    this.absentCount = 0,
    this.lateCount = 0,
    this.excusedCount = 0,
    this.attendanceRate = 0.0,
    this.totalHomework = 0,
    this.completedHomework = 0,
    this.pendingHomework = 0,
    this.overdueHomework = 0,
    this.totalPaid = 0.0,
    this.pendingPayments = 0.0,
    this.totalAmount = 0.0,
    this.notes,
    this.customData,
  });

  factory TeacherStudentLink.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TeacherStudentLink(
      id: doc.id,
      teacherId: data['teacherId'] as String,
      studentId: data['studentId'] as String,
      groupId: data['groupId'] as String? ?? '',
      linkedAt: data['linkedAt'] != null
          ? (data['linkedAt'] as Timestamp).toDate()
          : DateTime.now(),
      isActive: data['isActive'] as bool? ?? true,
      studentName: data['studentName'] as String? ?? '',
      studentPhone: data['studentPhone'] as String? ?? '',
      studentGrade: data['studentGrade'] as String? ?? '',
      studentPhotoUrl: data['studentPhotoUrl'] as String?,
      teacherName: data['teacherName'] as String? ?? '',
      subject: data['subject'] as String? ?? '',
      groupName: data['groupName'] as String? ?? '',
      totalSessions: data['totalSessions'] as int? ?? 0,
      presentCount: data['presentCount'] as int? ?? 0,
      absentCount: data['absentCount'] as int? ?? 0,
      lateCount: data['lateCount'] as int? ?? 0,
      excusedCount: data['excusedCount'] as int? ?? 0,
      attendanceRate: (data['attendanceRate'] as num?)?.toDouble() ?? 0.0,
      totalHomework: data['totalHomework'] as int? ?? 0,
      completedHomework: data['completedHomework'] as int? ?? 0,
      pendingHomework: data['pendingHomework'] as int? ?? 0,
      overdueHomework: data['overdueHomework'] as int? ?? 0,
      totalPaid: (data['totalPaid'] as num?)?.toDouble() ?? 0.0,
      pendingPayments: (data['pendingPayments'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
      notes: data['notes'] as String?,
      customData: data['customData'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'teacherId': teacherId,
      'studentId': studentId,
      'groupId': groupId,
      'linkedAt': Timestamp.fromDate(linkedAt),
      'isActive': isActive,
      'studentName': studentName,
      'studentPhone': studentPhone,
      'studentGrade': studentGrade,
      'studentPhotoUrl': studentPhotoUrl,
      'teacherName': teacherName,
      'subject': subject,
      'groupName': groupName,
      'totalSessions': totalSessions,
      'presentCount': presentCount,
      'absentCount': absentCount,
      'lateCount': lateCount,
      'excusedCount': excusedCount,
      'attendanceRate': attendanceRate,
      'totalHomework': totalHomework,
      'completedHomework': completedHomework,
      'pendingHomework': pendingHomework,
      'overdueHomework': overdueHomework,
      'totalPaid': totalPaid,
      'pendingPayments': pendingPayments,
      'totalAmount': totalAmount,
      'notes': notes,
      'customData': customData,
    };
  }

  TeacherStudentLink copyWith({
    String? id,
    String? teacherId,
    String? studentId,
    String? groupId,
    DateTime? linkedAt,
    bool? isActive,
    String? studentName,
    String? studentPhone,
    String? studentGrade,
    String? studentPhotoUrl,
    String? teacherName,
    String? subject,
    String? groupName,
    int? totalSessions,
    int? presentCount,
    int? absentCount,
    int? lateCount,
    int? excusedCount,
    double? attendanceRate,
    int? totalHomework,
    int? completedHomework,
    int? pendingHomework,
    int? overdueHomework,
    double? totalPaid,
    double? pendingPayments,
    double? totalAmount,
    String? notes,
    Map<String, dynamic>? customData,
  }) {
    return TeacherStudentLink(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      studentId: studentId ?? this.studentId,
      groupId: groupId ?? this.groupId,
      linkedAt: linkedAt ?? this.linkedAt,
      isActive: isActive ?? this.isActive,
      studentName: studentName ?? this.studentName,
      studentPhone: studentPhone ?? this.studentPhone,
      studentGrade: studentGrade ?? this.studentGrade,
      studentPhotoUrl: studentPhotoUrl ?? this.studentPhotoUrl,
      teacherName: teacherName ?? this.teacherName,
      subject: subject ?? this.subject,
      groupName: groupName ?? this.groupName,
      totalSessions: totalSessions ?? this.totalSessions,
      presentCount: presentCount ?? this.presentCount,
      absentCount: absentCount ?? this.absentCount,
      lateCount: lateCount ?? this.lateCount,
      excusedCount: excusedCount ?? this.excusedCount,
      attendanceRate: attendanceRate ?? this.attendanceRate,
      totalHomework: totalHomework ?? this.totalHomework,
      completedHomework: completedHomework ?? this.completedHomework,
      pendingHomework: pendingHomework ?? this.pendingHomework,
      overdueHomework: overdueHomework ?? this.overdueHomework,
      totalPaid: totalPaid ?? this.totalPaid,
      pendingPayments: pendingPayments ?? this.pendingPayments,
      totalAmount: totalAmount ?? this.totalAmount,
      notes: notes ?? this.notes,
      customData: customData ?? this.customData,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        studentId,
        groupId,
        linkedAt,
        isActive,
        studentName,
        studentPhone,
        studentGrade,
        studentPhotoUrl,
        teacherName,
        subject,
        groupName,
        totalSessions,
        presentCount,
        absentCount,
        lateCount,
        excusedCount,
        attendanceRate,
        totalHomework,
        completedHomework,
        pendingHomework,
        overdueHomework,
        totalPaid,
        pendingPayments,
        totalAmount,
        notes,
        customData,
      ];
}

class PaginatedStudents extends Equatable {
  final List<StudentModel> students;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final int total;

  const PaginatedStudents({
    required this.students,
    this.lastDocument,
    this.hasMore = false,
    this.total = 0,
  });

  @override
  List<Object?> get props => [students, lastDocument, hasMore, total];
}
