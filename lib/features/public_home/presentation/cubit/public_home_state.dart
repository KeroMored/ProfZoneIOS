import 'package:equatable/equatable.dart';

import '../../data/models/teacher_public_profile_model.dart';

abstract class PublicHomeState extends Equatable {
  const PublicHomeState();

  @override
  List<Object?> get props => [];
}

class PublicHomeInitial extends PublicHomeState {}

class PublicHomeLoading extends PublicHomeState {}

class PublicHomeLoaded extends PublicHomeState {
  final List<TeacherPublicProfileModel> allTeachers;
  final List<TeacherPublicProfileModel> featuredTeachers;

  const PublicHomeLoaded({
    required this.allTeachers,
    required this.featuredTeachers,
  });

  @override
  List<Object?> get props => [allTeachers, featuredTeachers];
}

class PublicHomeError extends PublicHomeState {
  final String message;

  const PublicHomeError(this.message);

  @override
  List<Object?> get props => [message];
}

// Search state
class PublicHomeSearching extends PublicHomeState {}

class PublicHomeSearchResults extends PublicHomeState {
  final List<TeacherPublicProfileModel> results;
  final String query;

  const PublicHomeSearchResults({
    required this.results,
    required this.query,
  });

  @override
  List<Object?> get props => [results, query];
}

// Teacher profile state
class TeacherProfileLoading extends PublicHomeState {}

class TeacherProfileLoaded extends PublicHomeState {
  final TeacherPublicProfileModel teacher;

  const TeacherProfileLoaded(this.teacher);

  @override
  List<Object?> get props => [teacher];
}

class TeacherProfileError extends PublicHomeState {
  final String message;

  const TeacherProfileError(this.message);

  @override
  List<Object?> get props => [message];
}

// Subject teachers state
class SubjectTeachersLoading extends PublicHomeState {}

class SubjectTeachersLoaded extends PublicHomeState {
  final List<TeacherPublicProfileModel> teachers;
  final String subjectId;

  const SubjectTeachersLoaded({
    required this.teachers,
    required this.subjectId,
  });

  @override
  List<Object?> get props => [teachers, subjectId];
}

class SubjectTeachersError extends PublicHomeState {
  final String message;

  const SubjectTeachersError(this.message);

  @override
  List<Object?> get props => [message];
}
