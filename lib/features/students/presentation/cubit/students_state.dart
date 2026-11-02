import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../data/models/student_model.dart';

abstract class StudentsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class StudentsInitial extends StudentsState {}

class StudentsLoading extends StudentsState {}

class StudentsLoaded extends StudentsState {
  final List<StudentModel> students;
  final bool hasMore;
  final int total;
  final DocumentSnapshot? lastDocument;

  StudentsLoaded({
    required this.students,
    this.hasMore = false,
    this.total = 0,
    this.lastDocument,
  });

  @override
  List<Object?> get props => [students, hasMore, total, lastDocument];
}

class StudentsLoadingMore extends StudentsState {
  final List<StudentModel> currentStudents;

  StudentsLoadingMore(this.currentStudents);

  @override
  List<Object?> get props => [currentStudents];
}

class StudentsError extends StudentsState {
  final String message;

  StudentsError(this.message);

  @override
  List<Object?> get props => [message];
}

class StudentCreating extends StudentsState {}

class StudentCreated extends StudentsState {
  final StudentModel student;

  StudentCreated(this.student);

  @override
  List<Object?> get props => [student];
}

class StudentUpdating extends StudentsState {}

class StudentUpdated extends StudentsState {}

class StudentDeleting extends StudentsState {}

class StudentDeleted extends StudentsState {}

class StudentOperationError extends StudentsState {
  final String message;

  StudentOperationError(this.message);

  @override
  List<Object?> get props => [message];
}
