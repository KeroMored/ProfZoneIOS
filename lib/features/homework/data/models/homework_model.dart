import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum HomeworkStatus { active, archived }

enum HomeworkAssignmentType {
  singleStudent,
  multipleStudents,
  singleGroup,
  multipleGroups,
  entireGrade,
}

class HomeworkModel extends Equatable {
  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final String description;
  final DateTime deadline;
  final HomeworkStatus status;
  final HomeworkAssignmentType assignmentType;
  
  // Assignment targets
  final List<String> studentIds;
  final List<String> groupIds;
  final int? grade;
  
  // Attachments
  final List<String> imageUrls;
  final List<String> pdfUrls;
  final List<AttachmentModel> attachments;
  
  // Statistics
  final int totalAssigned;
  final int completedCount;
  final int pendingCount;
  
  final DateTime createdAt;
  final DateTime updatedAt;

  const HomeworkModel({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.description,
    required this.deadline,
    this.status = HomeworkStatus.active,
    required this.assignmentType,
    this.studentIds = const [],
    this.groupIds = const [],
    this.grade,
    this.imageUrls = const [],
    this.pdfUrls = const [],
    this.attachments = const [],
    this.totalAssigned = 0,
    this.completedCount = 0,
    this.pendingCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        teacherId,
        title,
        description,
        deadline,
        status,
        assignmentType,
        studentIds,
        groupIds,
        grade,
        imageUrls,
        pdfUrls,
        totalAssigned,
        completedCount,
        pendingCount,
        createdAt,
        updatedAt,
      ];

  HomeworkModel copyWith({
    String? id,
    String? teacherId,
    String? teacherName,
    String? title,
    String? description,
    DateTime? deadline,
    HomeworkStatus? status,
    HomeworkAssignmentType? assignmentType,
    List<String>? studentIds,
    List<String>? groupIds,
    int? grade,
    List<String>? imageUrls,
    List<String>? pdfUrls,
    List<AttachmentModel>? attachments,
    int? totalAssigned,
    int? completedCount,
    int? pendingCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HomeworkModel(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      assignmentType: assignmentType ?? this.assignmentType,
      studentIds: studentIds ?? this.studentIds,
      groupIds: groupIds ?? this.groupIds,
      grade: grade ?? this.grade,
      imageUrls: imageUrls ?? this.imageUrls,
      pdfUrls: pdfUrls ?? this.pdfUrls,
      attachments: attachments ?? this.attachments,
      totalAssigned: totalAssigned ?? this.totalAssigned,
      completedCount: completedCount ?? this.completedCount,
      pendingCount: pendingCount ?? this.pendingCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'description': description,
      'deadline': Timestamp.fromDate(deadline),
      'status': status.name,
      'assignmentType': assignmentType.name,
      'studentIds': studentIds,
      'groupIds': groupIds,
      'grade': grade,
      'imageUrls': imageUrls,
      'pdfUrls': pdfUrls,
      'attachments': attachments.map((a) => a.toJson()).toList(),
      'totalAssigned': totalAssigned,
      'completedCount': completedCount,
      'pendingCount': pendingCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory HomeworkModel.fromJson(Map<String, dynamic> json) {
    return HomeworkModel(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      teacherName: json['teacherName'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      deadline: (json['deadline'] as Timestamp).toDate(),
      status: HomeworkStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => HomeworkStatus.active,
      ),
      assignmentType: HomeworkAssignmentType.values.firstWhere(
        (e) => e.name == json['assignmentType'],
      ),
      studentIds: List<String>.from(json['studentIds'] ?? []),
      groupIds: List<String>.from(json['groupIds'] ?? []),
      grade: json['grade'] as int?,
      imageUrls: List<String>.from(json['imageUrls'] ?? []),
      pdfUrls: List<String>.from(json['pdfUrls'] ?? []),
      attachments: (json['attachments'] as List?)
              ?.map((a) => AttachmentModel.fromJson(a))
              .toList() ??
          [],
      totalAssigned: json['totalAssigned'] as int? ?? 0,
      completedCount: json['completedCount'] as int? ?? 0,
      pendingCount: json['pendingCount'] as int? ?? 0,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
    );
  }
}

class AttachmentModel extends Equatable {
  final String id;
  final String name;
  final String url;
  final String type; // 'image' or 'pdf'
  final int size;

  const AttachmentModel({
    required this.id,
    required this.name,
    required this.url,
    required this.type,
    required this.size,
  });

  @override
  List<Object?> get props => [id, name, url, type, size];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'type': type,
      'size': size,
    };
  }

  factory AttachmentModel.fromJson(Map<String, dynamic> json) {
    return AttachmentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      type: json['type'] as String,
      size: json['size'] as int,
    );
  }
}
