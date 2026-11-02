import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/unlocks_repository.dart';
import '../../data/models/payment_method.dart';
import 'unlocks_state.dart';

class UnlocksCubit extends Cubit<UnlocksState> {
  final UnlocksRepository repository;

  UnlocksCubit({required this.repository}) : super(UnlocksInitial());

  Future<void> loadPlaylistUnlocks(String playlistId) async {
    emit(UnlocksLoading());
    try {
      final unlocks = await repository.getPlaylistUnlocks(playlistId);
      emit(UnlocksLoaded(unlocks));
    } catch (e) {
      emit(UnlocksError(e.toString()));
    }
  }

  Future<void> loadStudentUnlocks(String studentId) async {
    emit(UnlocksLoading());
    try {
      final unlocks = await repository.getStudentUnlocks(studentId);
      emit(UnlocksLoaded(unlocks));
    } catch (e) {
      emit(UnlocksError(e.toString()));
    }
  }

  Future<void> createUnlock({
    required String teacherId,
    required String playlistId,
    required String studentId,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    emit(UnlockCreating());
    try {
      final unlock = await repository.createUnlock(
        teacherId: teacherId,
        playlistId: playlistId,
        studentId: studentId,
        paymentMethod: paymentMethod,
        notes: notes,
      );
      emit(UnlockCreated(unlock));
    } catch (e) {
      emit(UnlocksError(e.toString()));
    }
  }

  Future<void> deleteUnlock(String unlockId) async {
    emit(UnlockDeleting());
    try {
      await repository.deleteUnlock(unlockId);
      emit(UnlockDeleted());
    } catch (e) {
      emit(UnlocksError(e.toString()));
    }
  }
}
