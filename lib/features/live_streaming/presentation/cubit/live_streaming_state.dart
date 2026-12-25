part of 'live_streaming_cubit.dart';

class LiveStreamingState extends Equatable {
  final bool isLoading;
  final bool isLoadingMore;
  final bool isLoadingAttendance;
  final String? error;
  final String? message;
  final List<LiveSessionModel> liveSessions;
  final bool hasMoreLives;
  final LiveSessionModel? currentLive;
  final List<LiveAttendanceModel> attendance;

  const LiveStreamingState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isLoadingAttendance = false,
    this.error,
    this.message,
    this.liveSessions = const [],
    this.hasMoreLives = false,
    this.currentLive,
    this.attendance = const [],
  });

  LiveStreamingState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLoadingAttendance,
    String? error,
    String? message,
    List<LiveSessionModel>? liveSessions,
    bool? hasMoreLives,
    LiveSessionModel? currentLive,
    List<LiveAttendanceModel>? attendance,
  }) {
    return LiveStreamingState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLoadingAttendance: isLoadingAttendance ?? this.isLoadingAttendance,
      error: error,
      message: message,
      liveSessions: liveSessions ?? this.liveSessions,
      hasMoreLives: hasMoreLives ?? this.hasMoreLives,
      currentLive: currentLive ?? this.currentLive,
      attendance: attendance ?? this.attendance,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isLoadingMore,
        isLoadingAttendance,
        error,
        message,
        liveSessions,
        hasMoreLives,
        currentLive,
        attendance,
      ];
}
