part of 'live_streaming_cubit.dart';

class LiveStreamingState extends Equatable {
  final bool isLoading;
  final bool isLoadingAttendance;
  final String? error;
  final String? message;
  final List<LiveSessionModel> liveSessions;
  final LiveSessionModel? currentLive;
  final List<LiveAttendanceModel> attendance;

  const LiveStreamingState({
    this.isLoading = false,
    this.isLoadingAttendance = false,
    this.error,
    this.message,
    this.liveSessions = const [],
    this.currentLive,
    this.attendance = const [],
  });

  LiveStreamingState copyWith({
    bool? isLoading,
    bool? isLoadingAttendance,
    String? error,
    String? message,
    List<LiveSessionModel>? liveSessions,
    LiveSessionModel? currentLive,
    List<LiveAttendanceModel>? attendance,
  }) {
    return LiveStreamingState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingAttendance: isLoadingAttendance ?? this.isLoadingAttendance,
      error: error,
      message: message,
      liveSessions: liveSessions ?? this.liveSessions,
      currentLive: currentLive ?? this.currentLive,
      attendance: attendance ?? this.attendance,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isLoadingAttendance,
        error,
        message,
        liveSessions,
        currentLive,
        attendance,
      ];
}
