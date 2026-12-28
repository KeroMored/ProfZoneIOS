import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/models/live_session_model.dart';
import '../../data/models/live_attendance_model.dart';
import '../../data/models/live_sessions_page.dart';
import '../../domain/repositories/live_streaming_repository.dart';

part 'live_streaming_state.dart';

class LiveStreamingCubit extends Cubit<LiveStreamingState> {
  final LiveStreamingRepository repository;
  StreamSubscription? _liveSessionsSubscription;
  StreamSubscription? _currentLiveSubscription;

  /// كورسور صفحة لايفات المدرس — الصفحة اللي بعدها بتبدأ من عنده.
  LiveSessionsCursor? _teacherLivesCursor;

  /// حجم صفحة لايفات المدرس.
  static const int teacherLivesPageSize = 10;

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

  /// أول صفحة من لايفات المدرس (10 لايفات).
  Future<void> loadTeacherLiveSessions(String teacherId) async {
    _liveSessionsSubscription?.cancel();
    _liveSessionsSubscription = null;
    _teacherLivesCursor = null;

    emit(state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      hasMoreLives: true,
      error: null,
    ));

    final result = await repository.getTeacherLiveSessionsPage(
      teacherId: teacherId,
      limit: teacherLivesPageSize,
    );

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (page) {
        _teacherLivesCursor = page.next;
        emit(state.copyWith(
          isLoading: false,
          liveSessions: page.items,
          hasMoreLives: page.hasMore,
        ));
      },
    );
  }

  /// الصفحة اللي بعدها من لايفات المدرس (10 كمان).
  Future<void> loadMoreTeacherLiveSessions(String teacherId) async {
    if (state.isLoadingMore || !state.hasMoreLives) return;
    final cursor = _teacherLivesCursor;
    if (cursor == null) return;

    emit(state.copyWith(isLoadingMore: true, error: null));

    final result = await repository.getTeacherLiveSessionsPage(
      teacherId: teacherId,
      cursor: cursor,
      limit: teacherLivesPageSize,
    );

    result.fold(
      (error) => emit(state.copyWith(isLoadingMore: false, error: error)),
      (page) {
        _teacherLivesCursor = page.next;
        // بنضم بس اللي مش موجود: لو اتضاف لايف جديد وانت بتسكرول، الصفحة
        // الجديدة ممكن ترجع عنصر شوفته قبل كده.
        final seen = state.liveSessions.map((live) => live.id).toSet();
        final merged = <LiveSessionModel>[
          ...state.liveSessions,
          ...page.items.where((live) => !seen.contains(live.id)),
        ];
        emit(state.copyWith(
          isLoadingMore: false,
          liveSessions: merged,
          hasMoreLives: page.hasMore,
        ));
      },
    );
  }

  /// بنبدّل عنصر واحد في القايمة بعد أي تعديل، من غير قراءة جديدة من فايربيز.
  List<LiveSessionModel> _replaceLive(
    String liveId,
    LiveSessionModel Function(LiveSessionModel live) change,
  ) {
    return state.liveSessions
        .map((live) => live.id == liveId ? change(live) : live)
        .toList();
  }

  /// آخر طالب اتحمّلت لايفاته — بنستخدمه في التحديث اليدوي.
  String? _studentId;

  /// Load student's live sessions
  void loadStudentLiveSessions(String studentId) {
    _studentId = studentId;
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

  /// تحديث يدوي لصفحة لايفات الطالب (زرار التحديث / السحب لتحت).
  ///
  /// مفيش listener دايم على اللايفات: الطالب بيحدّث بنفسه لما مدرس ينزّل
  /// لايف جديد. بنستنى أول نتيجة ترجع عشان مؤشر التحديث يقفل صح.
  Future<void> refreshStudentLiveSessions() async {
    final studentId = _studentId;
    if (studentId == null) return;

    loadStudentLiveSessions(studentId);

    try {
      await stream
          .firstWhere((state) => state.isLoading == false)
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      // مهلة أو قفل للـ stream: الحالة اللي وصلت هي اللي هتتعرض.
    }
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
        // القايمة مبقتش stream، فبنحدّث الكارت نفسه بدل ما نقرا من جديد.
        liveSessions: _replaceLive(
          liveId,
          (live) => live.copyWith(
            status: LiveStatus.live,
            startedAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ),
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
        liveSessions: _replaceLive(
          liveId,
          (live) => live.copyWith(
            status: LiveStatus.ended,
            endedAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ),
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
        liveSessions: state.liveSessions
            .where((live) => live.id != liveId)
            .toList(),
        message: 'تم حذف الـ Live',
      )),
    );
  }

  /// تعديل بيانات لايف (العنوان / الوصف / الميعاد).
  Future<void> updateLiveSession({
    required String liveId,
    required String title,
    String? description,
    DateTime? scheduledAt,
    bool clearScheduledAt = false,
  }) async {
    emit(state.copyWith(isLoading: true, error: null));

    final result = await repository.updateLiveSession(
      liveId: liveId,
      title: title,
      description: description,
      scheduledAt: scheduledAt,
      clearScheduledAt: clearScheduledAt,
    );

    result.fold(
      (error) => emit(state.copyWith(isLoading: false, error: error)),
      (_) => emit(state.copyWith(
        isLoading: false,
        liveSessions: _replaceLive(
          liveId,
          (live) => LiveSessionModel(
            id: live.id,
            teacherId: live.teacherId,
            teacherName: live.teacherName,
            title: title,
            description:
                (description ?? '').trim().isEmpty ? null : description,
            scheduledAt:
                clearScheduledAt ? null : (scheduledAt ?? live.scheduledAt),
            startedAt: live.startedAt,
            endedAt: live.endedAt,
            status: live.status,
            roomName: live.roomName,
            groupIds: live.groupIds,
            raisedHands: live.raisedHands,
            micPermissions: live.micPermissions,
            viewerCount: live.viewerCount,
            createdAt: live.createdAt,
            updatedAt: DateTime.now(),
          ),
        ),
        message: 'تم تعديل الـ Live',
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
