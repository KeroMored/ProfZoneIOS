import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/logger.dart';
import '../../data/repositories/public_teachers_repository.dart';
import 'public_home_state.dart';

class PublicHomeCubit extends Cubit<PublicHomeState> {
  final PublicTeachersRepository repository;
  int _retryCount = 0;
  static const int _maxAutoRetries = 2;

  PublicHomeCubit({required this.repository}) : super(PublicHomeInitial());

  /// Load home screen data (all teachers + featured)
  /// With automatic retry logic for better UX
  Future<void> loadHomeData({bool isManualRetry = false}) async {
    // Reset retry count on manual retry
    if (isManualRetry) {
      _retryCount = 0;
    }

    emit(PublicHomeLoading());

    try {
      // Add a reasonable timeout for the entire operation
      final results = await Future.wait([
        repository.getAllActiveTeachers(),
        repository.getFeaturedTeachers(),
      ]).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          AppLogger.warning('Load home data timed out after 15 seconds');
          // Return empty results on timeout instead of crashing
          return [
            (teachers: null, failure: null),
            (teachers: null, failure: null),
          ];
        },
      );

      final allTeachersResult = results[0];
      final featuredTeachersResult = results[1];

      // Check if we got data
      final hasTeachers = allTeachersResult.teachers != null && 
                          allTeachersResult.teachers!.isNotEmpty;

      // If we got data, show it even if there were errors
      if (hasTeachers) {
        AppLogger.info('Successfully loaded ${allTeachersResult.teachers!.length} teachers');
        _retryCount = 0; // Reset on success
        
        emit(PublicHomeLoaded(
          allTeachers: allTeachersResult.teachers ?? [],
          featuredTeachers: featuredTeachersResult.teachers ?? [],
        ));
        return;
      }

      // No data received - check if we should auto-retry
      if (_retryCount < _maxAutoRetries && !isManualRetry) {
        _retryCount++;
        final delay = Duration(seconds: _retryCount * 2); // 2s, 4s
        AppLogger.info('Auto-retry #$_retryCount after ${delay.inSeconds}s delay');
        
        // Wait before retrying
        await Future.delayed(delay);
        
        // Retry without emitting error
        return loadHomeData();
      }

      // All retries exhausted - show empty state instead of error
      // This allows the UI to show subjects even if no teachers are available
      AppLogger.warning('No teachers loaded after $_retryCount retries - showing empty state');
      _retryCount = 0;
      
      emit(PublicHomeLoaded(
        allTeachers: [],
        featuredTeachers: [],
      ));
      return;
      
    } catch (e) {
      AppLogger.error('Unexpected error loading home data', e);
      
      // Auto-retry on unexpected errors too
      if (_retryCount < _maxAutoRetries && !isManualRetry) {
        _retryCount++;
        final delay = Duration(seconds: _retryCount * 2);
        AppLogger.info('Auto-retry #$_retryCount after error: $e');
        await Future.delayed(delay);
        return loadHomeData();
      }
      
      // After all retries, show empty state instead of error
      AppLogger.warning('Showing empty state after unexpected error: $e');
      _retryCount = 0;
      if (!isClosed) {
        emit(PublicHomeLoaded(
          allTeachers: [],
          featuredTeachers: [],
        ));
      }
    }
  }

  /// Search for teachers
  Future<void> searchTeachers(String query) async {
    if (query.trim().isEmpty) {
      loadHomeData();
      return;
    }

    emit(PublicHomeSearching());

    try {
      final result = await repository.searchTeachers(query);

      if (result.failure != null) {
        if (!isClosed) {
          emit(PublicHomeError(result.failure!.message));
        }
        return;
      }

      emit(PublicHomeSearchResults(
        results: result.teachers ?? [],
        query: query,
      ));
    } catch (e) {
      AppLogger.error('Failed to search teachers: $query', e);
      if (!isClosed) {
        emit(PublicHomeError('فشل البحث. حاول مرة أخرى.'));
      }
    }
  }

  /// Load teacher profile by ID
  Future<void> loadTeacherProfile(String teacherId) async {
    emit(TeacherProfileLoading());

    try {
      final result = await repository.getTeacherById(teacherId);

      if (result.failure != null) {
        if (!isClosed) {
          emit(TeacherProfileError(result.failure!.message));
        }
        return;
      }

      if (result.teacher == null) {
        if (!isClosed) {
          emit(const TeacherProfileError('المدرس غير موجود'));
        }
        return;
      }

      emit(TeacherProfileLoaded(result.teacher!));
    } catch (e) {
      AppLogger.error('Failed to load teacher: $teacherId', e);
      if (!isClosed) {
        emit(const TeacherProfileError('فشل تحميل بيانات المدرس'));
      }
    }
  }

  /// Load teachers by subject
  Future<void> loadTeachersBySubject(String subjectId) async {
    emit(SubjectTeachersLoading());

    try {
      final result = await repository.getTeachersBySubject(subjectId);

      if (result.failure != null) {
        if (!isClosed) {
          emit(SubjectTeachersError(result.failure!.message));
        }
        return;
      }

      emit(SubjectTeachersLoaded(
        teachers: result.teachers ?? [],
        subjectId: subjectId,
      ));
    } catch (e) {
      AppLogger.error('Failed to load teachers by subject: $subjectId', e);
      if (!isClosed) {
        emit(const SubjectTeachersError('فشل تحميل المدرسين'));
      }
    }
  }

  /// Reset to initial state
  void reset() {
    if (!isClosed) {
      emit(PublicHomeInitial());
    }
  }
}
