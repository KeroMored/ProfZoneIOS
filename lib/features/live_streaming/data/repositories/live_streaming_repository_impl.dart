import 'package:dartz/dartz.dart';
import '../../domain/repositories/live_streaming_repository.dart';
import '../datasources/live_streaming_remote_datasource.dart';
import '../models/live_session_model.dart';
import '../models/live_attendance_model.dart';
import '../models/live_sessions_page.dart';

class LiveStreamingRepositoryImpl implements LiveStreamingRepository {
  final LiveStreamingRemoteDataSource remoteDataSource;

  LiveStreamingRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<String, String>> createLiveSession({
    required String title,
    String? description,
    DateTime? scheduledAt,
    List<String> groupIds = const [],
  }) async {
    try {
      final liveId = await remoteDataSource.createLiveSession(
        title: title,
        description: description,
        scheduledAt: scheduledAt,
        groupIds: groupIds,
      );
      return Right(liveId);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, LiveSessionsPage>> getTeacherLiveSessionsPage({
    required String teacherId,
    LiveSessionsCursor? cursor,
    int? limit,
  }) async {
    try {
      final page = await remoteDataSource.getTeacherLiveSessionsPage(
        teacherId: teacherId,
        cursor: cursor,
        limit: limit,
      );
      return Right(page);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> updateLiveSession({
    required String liveId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    bool? clearScheduledAt,
  }) async {
    try {
      await remoteDataSource.updateLiveSession(
        liveId: liveId,
        title: title,
        description: description,
        scheduledAt: scheduledAt,
        clearScheduledAt: clearScheduledAt,
      );
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Stream<Either<String, List<LiveSessionModel>>> getStudentLiveSessions(
      String studentId) {
    try {
      return remoteDataSource
          .getStudentLiveSessions(studentId)
          .map<Either<String, List<LiveSessionModel>>>(
              (sessions) => Right(sessions))
          .handleError((error) => Left(error.toString()));
    } catch (e) {
      return Stream.value(Left(e.toString()));
    }
  }

  @override
  Stream<Either<String, LiveSessionModel>> getLiveSession(String liveId) {
    try {
      return remoteDataSource
          .getLiveSession(liveId)
          .map<Either<String, LiveSessionModel>>((session) => Right(session))
          .handleError((error) => Left(error.toString()));
    } catch (e) {
      return Stream.value(Left(e.toString()));
    }
  }

  @override
  Future<Either<String, void>> startLiveSession(String liveId) async {
    try {
      await remoteDataSource.startLiveSession(liveId);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> endLiveSession(String liveId) async {
    try {
      await remoteDataSource.endLiveSession(liveId);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> deleteLiveSession(String liveId) async {
    try {
      await remoteDataSource.deleteLiveSession(liveId);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, Map<String, dynamic>>> getLiveKitToken({
    required String roomName,
    required String role,
  }) async {
    try {
      final token = await remoteDataSource.getLiveKitToken(
        roomName: roomName,
        role: role,
      );
      return Right(token);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> raiseHand(String liveId,
      {String? studentName}) async {
    try {
      await remoteDataSource.raiseHand(liveId, studentName: studentName);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> lowerHand(String liveId) async {
    try {
      await remoteDataSource.lowerHand(liveId);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> grantMic(
      String roomName, String studentUid) async {
    try {
      await remoteDataSource.grantMic(roomName, studentUid);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> revokeMic(
      String roomName, String studentUid) async {
    try {
      await remoteDataSource.revokeMic(roomName, studentUid);
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Future<Either<String, List<LiveAttendanceModel>>> getLiveAttendance(
      String liveId) async {
    try {
      final attendance = await remoteDataSource.getLiveAttendance(liveId);
      return Right(attendance);
    } catch (e) {
      return Left(e.toString());
    }
  }
}
