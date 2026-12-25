import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/models/live_session_model.dart';
import '../../data/models/live_attendance_model.dart';
import '../../domain/repositories/live_streaming_repository.dart';

part 'live_streaming_state.dart';

class LiveStreamingCubit extends Cubit<LiveStreamingState> {
  final LiveStreamingRepository repository;
  StreamSubscription? _liveSessionsSubscription;
  StreamSubscription? _currentLiveSubscription;

  /// آخر إيرور حقيقي رجع من createLiveToken (كود + رسالة السيرفر).
  String? _lastTokenError;
  String? get lastTokenError => _lastTokenError;

  LiveStreamingCubit({required this.repository})
      : super(const LiveStreamingState());

  /// Create new live session
  Future<void> createLiveSession({
    required String title,
    String? description,
    DateTime? scheduledAt,
    List<String> groupIds = const [],
  }) async {
    emit(state.copyWith(isLoading: true, error: null));

    final result = await repository.createLiveSession(
      title: title,
      description: description,
      scheduledAt: scheduledAt,
      groupIds: groupIds,
    );

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (liveId) => emit(state.copyWith(
        isLoading: false,
        message: 'تم إنشاء الـ Live بنجاح',
      )),
    );
  }

  /// Load teacher's live sessions
  void loadTeacherLiveSessions(String teacherId) {
    emit(state.copyWith(isLoading: true, error: null));

    _liveSessionsSubscription?.cancel();
    _liveSessionsSubscription =
        repository.getTeacherLiveSessions(teacherId).listen(
      (result) {
        result.fold(
          (error) => emit(state.copyWith(isLoading: false, error: error)),
          (sessions) => emit(state.copyWith(
            isLoading: false,
            liveSessions: sessions,
          )),
        );
      },
      onError: (error) {
        emit(state.copyWith(isLoading: false, error: error.toString()));
      },
    );
  }

  /// Load student's live sessions
  void loadStudentLiveSessions(String studentId) {
    emit(state.copyWith(isLoading: true, error: null));

    _liveSessionsSubscription?.cancel();
    _liveSessionsSubscription =
        repository.getStudentLiveSessions(studentId).listen(
      (result) {
        result.fold(
          (error) => emit(state.copyWith(isLoading: false, error: error)),
          (sessions) => emit(state.copyWith(
            isLoading: false,
            liveSessions: sessions,
          )),
        );
      },
      onError: (error) {
        emit(state.copyWith(isLoading: false, error: error.toString()));
      },
    );
  }

  /// Load a single live session
  void loadLiveSession(String liveId) {
    _currentLiveSubscription?.cancel();
    _currentLiveSubscription = repository.getLiveSession(liveId).listen(
      (result) {
        result.fold(
          (error) => emit(state.copyWith(error: error)),
          (session) => emit(state.copyWith(currentLive: session)),
        );
      },
      onError: (error) {
        emit(state.copyWith(error: error.toString()));
      },
    );
  }

  /// Get live session stream (async version)
  Future<void> getLiveSessionStream(String liveId) async {
    emit(state.copyWith(isLoading: true, error: null));
    loadLiveSession(liveId);
    // Wait a bit for the stream to emit
    await Future.delayed(const Duration(milliseconds: 500));
    emit(state.copyWith(isLoading: false));
  }

  /// Load all live sessions (alias for compatibility)
  void loadLiveSessions() {
    // For now, just emit empty state - will be populated when user role is known
    emit(state.copyWith(isLoading: false, liveSessions: []));
  }

  /// Start live session
  Future<void> startLiveSession(String liveId) async {
    emit(state.copyWith(isLoading: true, error: null));

    final result = await repository.startLiveSession(liveId);

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (_) => emit(state.copyWith(
        isLoading: false,
        message: 'تم بدء الـ Live',
      )),
    );
  }

  /// End live session
  Future<void> endLiveSession(String liveId) async {
    emit(state.copyWith(isLoading: true, error: null));

    final result = await repository.endLiveSession(liveId);

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (_) => emit(state.copyWith(
        isLoading: false,
        message: 'تم إنهاء الـ Live',
      )),
    );
  }

  /// Delete a live session for good (owner only)
  Future<void> deleteLiveSession(String liveId) async {
    emit(state.copyWith(isLoading: true, error: null));

    final result = await repository.deleteLiveSession(liveId);

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (_) => emit(state.copyWith(
        isLoading: false,
        message: 'تم حذف الـ Live',
      )),
    );
  }

  /// Get LiveKit token
  Future<Map<String, dynamic>?> getLiveKitToken({
    required String roomName,
    required String role,
  }) async {
    _lastTokenError = null;
    final result = await repository.getLiveKitToken(
      roomName: roomName,
      role: role,
    );

    return result.fold(
      (error) {
        _lastTokenError = error;
        emit(state.copyWith(error: error));
        return null;
      },
      (token) {
        _lastTokenError = null;
        return token;
      },
    );
  }

  /// Raise hand
  Future<void> raiseHand(String liveId, {String? studentName}) async {
    final result = await repository.raiseHand(liveId, studentName: studentName);

    result.fold(
      (error) => emit(state.copyWith(error: error)),
      (_) => null,
    );
  }

  /// Lower hand
  Future<void> lowerHand(String liveId) async {
    final result = await repository.lowerHand(liveId);

    result.fold(
      (error) => emit(state.copyWith(error: error)),
      (_) => null,
    );
  }

  /// Grant mic to student
  Future<void> grantMic(String roomName, String studentUid) async {
    final result = await repository.grantMic(roomName, studentUid);

    result.fold(
      (error) => emit(state.copyWith(error: error)),
      (_) => emit(state.copyWith(message: 'تم منح المايك للطالب')),
    );
  }

  /// Revoke mic from student
  Future<void> revokeMic(String roomName, String studentUid) async {
    final result = await repository.revokeMic(roomName, studentUid);

    result.fold(
      (error) => emit(state.copyWith(error: error)),
      (_) => emit(state.copyWith(message: 'تم إيقاف المايك للطالب')),
    );
  }

  /// Load attendance
  Future<void> loadAttendance(String liveId) async {
    emit(state.copyWith(isLoadingAttendance: true));

    final result = await repository.getLiveAttendance(liveId);

    result.fold(
      (error) => emit(state.copyWith(
        isLoadingAttendance: false,
        error: error,
      )),
      (attendance) => emit(state.copyWith(
        isLoadingAttendance: false,
        attendance: attendance,
      )),
    );
  }

  /// Clear message
  void clearMessage() {
    emit(state.copyWith(message: null));
  }

  @override
  Future<void> close() {
    _liveSessionsSubscription?.cancel();
    _currentLiveSubscription?.cancel();
    return super.close();
  }
}
