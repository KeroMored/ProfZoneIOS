import 'package:equatable/equatable.dart';
import '../../data/models/unlock_record_model.dart';

abstract class UnlocksState extends Equatable {
  const UnlocksState();

  @override
  List<Object?> get props => [];
}

class UnlocksInitial extends UnlocksState {}

class UnlocksLoading extends UnlocksState {}

class UnlocksLoaded extends UnlocksState {
  final List<UnlockRecordModel> unlocks;

  const UnlocksLoaded(this.unlocks);

  @override
  List<Object?> get props => [unlocks];
}

class UnlocksError extends UnlocksState {
  final String message;

  const UnlocksError(this.message);

  @override
  List<Object?> get props => [message];
}

class UnlockCreating extends UnlocksState {}

class UnlockCreated extends UnlocksState {
  final UnlockRecordModel unlock;

  const UnlockCreated(this.unlock);

  @override
  List<Object?> get props => [unlock];
}

class UnlockDeleting extends UnlocksState {}

class UnlockDeleted extends UnlocksState {}
