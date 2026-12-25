import 'package:dartz/dartz.dart';
import '../../data/models/live_session_model.dart';
import '../../data/models/live_attendance_model.dart';
import '../../data/models/live_sessions_page.dart';

abstract class LiveStreamingRepository {
  /// Create a new live session
  Future<Either<String, String>> createLiveSession({
    required String title,
    String? description,
    DateTime? scheduledAt,
    List<String> groupIds = const [],
  });

  /// صفحة من لايفات المدرس (10 افتراضيًا)
  Future<Either<String, LiveSessionsPage>> getTeacherLiveSessionsPage({
    required String teacherId,
    LiveSessionsCursor? cursor,
    int? limit,
  });

  /// تعديل بيانات لايف
  Future<Either<String, void>> updateLiveSession({
    required String liveId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    bool? clearScheduledAt,
  });

  /// Get all live sessions for a student
  Stream<Either<String, List<LiveSessionModel>>> getStudentLiveSessions(
      String studentId);

  /// Get a single live session
  Stream<Either<String, LiveSessionModel>> getLiveSession(String liveId);

  /// Start a live session
  Future<Either<String, void>> startLiveSession(String liveId);

  /// End a live session
  Future<Either<String, void>> endLiveSession(String liveId);
  Future<Either<String, void>> deleteLiveSession(String liveId);

  /// Get LiveKit token
  Future<Either<String, Map<String, dynamic>>> getLiveKitToken({
    required String roomName,
    required String role,
  });

  /// Raise hand
  Future<Either<String, void>> raiseHand(String liveId, {String? studentName});

  /// Lower hand
  Future<Either<String, void>> lowerHand(String liveId);

  /// Grant mic permission to student
  Future<Either<String, void>> grantMic(String roomName, String studentUid);

  /// Revoke mic permission from student
  Future<Either<String, void>> revokeMic(String roomName, String studentUid);

  /// Get attendance for a live session
  Future<Either<String, List<LiveAttendanceModel>>> getLiveAttendance(
      String liveId);
}
