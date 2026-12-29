import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../data/models/group_model.dart';

abstract class GroupsState extends Equatable {
  const GroupsState();

  @override
  List<Object?> get props => [];
}

class GroupsInitial extends GroupsState {}

class GroupsLoading extends GroupsState {
  /// المجموعات اللي كانت معروضة قبل التحديث — بتفضل على الشاشة لحد ما
  /// النتيجة الجديدة توصل، عشان الصفحة ماتفضلش فاضية في النص.
  final List<GroupModel> previousGroups;

  const GroupsLoading({this.previousGroups = const []});

  @override
  List<Object?> get props => [previousGroups];
}

class GroupsLoaded extends GroupsState {
  final List<GroupModel> groups;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

  const GroupsLoaded({
    required this.groups,
    this.hasMore = true,
    this.lastDocument,
  });

  @override
  List<Object?> get props => [groups, hasMore, lastDocument];
}

class GroupsLoadingMore extends GroupsState {
  final List<GroupModel> currentGroups;

  const GroupsLoadingMore(this.currentGroups);

  @override
  List<Object?> get props => [currentGroups];
}

class GroupsError extends GroupsState {
  final String message;

  const GroupsError(this.message);

  @override
  List<Object?> get props => [message];
}

class GroupCreating extends GroupsState {}

class GroupCreated extends GroupsState {
  final GroupModel group;

  const GroupCreated(this.group);

  @override
  List<Object?> get props => [group];
}

class GroupUpdating extends GroupsState {}

class GroupUpdated extends GroupsState {}

class GroupDeleting extends GroupsState {}

class GroupDeleted extends GroupsState {}

class GroupArchiving extends GroupsState {}

class GroupArchived extends GroupsState {}

class GroupDetailLoading extends GroupsState {}

class GroupDetailLoaded extends GroupsState {
  final GroupModel group;
  final Map<String, dynamic> statistics;

  const GroupDetailLoaded({
    required this.group,
    required this.statistics,
  });

  @override
  List<Object?> get props => [group, statistics];
}

class GradesLoaded extends GroupsState {
  final List<String> grades;

  const GradesLoaded(this.grades);

  @override
  List<Object?> get props => [grades];
}
