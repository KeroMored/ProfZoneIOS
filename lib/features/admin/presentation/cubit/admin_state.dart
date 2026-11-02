import 'package:equatable/equatable.dart';

import '../../../auth/data/models/teacher_profile_model.dart';

abstract class AdminState extends Equatable {
  const AdminState();

  @override
  List<Object?> get props => [];
}

class AdminInitial extends AdminState {}

class AdminLoading extends AdminState {}

class AdminTeachersLoaded extends AdminState {
  final List<TeacherProfileModel> teachers;

  const AdminTeachersLoaded(this.teachers);

  @override
  List<Object?> get props => [teachers];
}

class AdminTeacherCreated extends AdminState {}

class AdminTeacherUpdated extends AdminState {}

class AdminTeacherDeleted extends AdminState {}

class AdminError extends AdminState {
  final String message;

  const AdminError(this.message);

  @override
  List<Object?> get props => [message];
}
