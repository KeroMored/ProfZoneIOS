import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/fcm_service.dart';
import '../../../../core/utils/logger.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository authRepository;
  StreamSubscription? _authStateSubscription;

  AuthCubit({required this.authRepository}) : super(AuthInitial()) {
    _initializeAuthListener();
  }

  void _initializeAuthListener() {
    _authStateSubscription = authRepository.authStateChanges.listen(
      (firebaseUser) async {
        try {
          // ✅ Check if cubit is closed BEFORE any emit
          if (isClosed) return;

          if (firebaseUser == null) {
            if (!isClosed) emit(AuthUnauthenticated());
          } else {
            await _loadCurrentUser();
          }
        } catch (e) {
          // If cubit is closed, emit will throw StateError
          // We can safely ignore it as the cubit is being disposed
          if (!isClosed) {
            AppLogger.error('Auth state listener error', e);
            emit(AuthError('Authentication error occurred'));
          }
        }
      },
      onError: (error) {
        // ✅ Check if cubit is closed before emitting error
        if (!isClosed) {
          try {
            AppLogger.error('Auth state listener error', error);
            emit(AuthError('Authentication error occurred'));
          } catch (e) {
            // Ignore if cubit is closed
          }
        }
      },
    );
  }

  Future<void> signInWithGoogle() async {
    emit(AuthLoading());

    final result = await authRepository.signInWithGoogle();

    if (isClosed) return; // Only check before emit after async operation
    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      emit(AuthAuthenticated(result.user!));

      // 🔔 Subscribe to FCM topics after successful login
      await _subscribeToFCMTopics(result.user!.id, result.user!.role.name);
    }
  }

  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    AppLogger.info('🔐 signInWithEmailPassword called - isClosed: $isClosed');
    emit(AuthLoading());

    AppLogger.info('📞 Calling authRepository.signInWithEmailPassword...');
    final result = await authRepository.signInWithEmailPassword(
      email: email,
      password: password,
    );

    AppLogger.info('✅ Auth result received - isClosed: $isClosed');
    if (isClosed) {
      AppLogger.warning('⚠️ Cubit is closed, skipping state emission');
      return; // Only check before emit after async operation
    }

    if (result.failure != null) {
      AppLogger.error('❌ Auth failed', result.failure!.message);
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      AppLogger.info('✅ Auth successful for user: ${result.user!.name}');
      emit(AuthAuthenticated(result.user!));

      // 🔔 Subscribe to FCM topics after successful login
      await _subscribeToFCMTopics(result.user!.id, result.user!.role.name);
    }
  }

  Future<void> signInWithStudentCode(
    String studentCode,
    bool bindDevice,
  ) async {
    emit(AuthLoading());

    final result = await authRepository.signInWithStudentCode(
      studentCode,
      bindDevice,
    );

    if (isClosed) return; // Only check before emit after async operation
    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      emit(AuthAuthenticated(result.user!));

      // 🔔 Subscribe to FCM topics after successful login
      await _subscribeToFCMTopics(result.user!.id, result.user!.role.name);
    }
  }

  Future<void> signInWithQRCode(String qrData) async {
    emit(AuthLoading());

    final result = await authRepository.signInWithQRCode(qrData);

    if (isClosed) return; // Only check before emit after async operation
    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      // Emit authenticated state immediately
      emit(AuthAuthenticated(result.user!));

      // 🔔 Subscribe to FCM topics after successful login
      await _subscribeToFCMTopics(result.user!.id, result.user!.role.name);
    }
  }

  Future<void> createTeacherAccountByAdmin({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String createdByAdminId,
  }) async {
    emit(AuthLoading());

    final result = await authRepository.createTeacherAccountByAdmin(
      email: email,
      name: name,
      phoneNumber: phoneNumber,
      password: password,
      createdByAdminId: createdByAdminId,
    );

    if (isClosed) return; // Only check before emit after async operation
    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      // Don't emit authenticated - just show success
      emit(const AuthTeacherCreated());
    }
  }

  Future<bool> isAdmin(String email) async {
    return await authRepository.isAdmin(email);
  }

  /// بعد ما الطالب يدخل بكود الطالب أو QR: بنحدّث الحالة المركزية على طول
  /// عشان كل الواجهات (الشريط العلوي والسفلي) تتغير مع بعض في نفس اللحظة
  /// من غير ما التطبيق يتقفل ويتفتح.
  void setAuthenticated(UserModel user) {
    if (isClosed) return;
    emit(AuthAuthenticated(user));
  }

  /// تسجيل الخروج من أي مسار (طالب/مدرس) — الشريط العلوي والسفلي بيسمعوا
  /// لنفس الحالة فبيتغيروا مع بعض.
  void setUnauthenticated() {
    if (isClosed) return;
    emit(AuthUnauthenticated());
  }

  Future<void> signOut() async {
    // ✅ Check if already closed
    if (isClosed) return;

    // 🔔 Unsubscribe from topics and delete FCM token before sign out
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      try {
        // If user is student, unsubscribe from all topics
        if (currentState.user.role.name == 'student') {
          await FCMService()
              .unsubscribeStudentFromAllTopics(currentState.user.id);
          AppLogger.info('✅ Student unsubscribed from all topics');
        }

        // Delete FCM token
        await FCMService().deleteTokenFromFirestore(currentState.user.id);
        AppLogger.info('✅ FCM token deleted');
      } catch (e) {
        AppLogger.error('Failed to cleanup FCM', e);
        // Continue with sign out even if FCM cleanup fails
      }
    }

    final result = await authRepository.signOut();

    if (isClosed) return; // Only check before emit after async operation
    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else {
      emit(AuthUnauthenticated());
    }
  }

  /// 🔔 Helper method to subscribe to FCM topics
  Future<void> _subscribeToFCMTopics(String userId, String role) async {
    try {
      print(
          '[AUTH_CUBIT] 🔔 Starting FCM topic subscription for user: $userId, role: $role');

      // Subscribe to FCM topics (no Firestore writes)
      await FCMService().autoSubscribeToTopics(
        userId: userId,
        role: role,
      );

      print('[AUTH_CUBIT] ✅ FCM subscription completed successfully');
      AppLogger.info('🔔 FCM subscription completed for user: $userId');
    } catch (e, stackTrace) {
      print('[AUTH_CUBIT] ❌ Failed to subscribe to FCM topics: $e');
      print('[AUTH_CUBIT] Stack trace: $stackTrace');
      AppLogger.error('❌ Failed to subscribe to FCM topics', e);
      // Don't throw - FCM is not critical for auth
    }
  }

  Future<void> _loadCurrentUser() async {
    if (isClosed) return; // Don't emit if cubit is closed

    final result = await authRepository.getCurrentUser();

    if (isClosed) return; // Check again after async operation

    if (result.failure != null) {
      emit(AuthError(result.failure!.message));
    } else if (result.user != null) {
      emit(AuthAuthenticated(result.user!));
      // 🔔 كل مرة الجلسة تترجع (فتح التطبيق) بنسجّل توكن الجهاز من جديد
      await FCMService().registerDevice(
        userId: result.user!.id,
        role: result.user!.role.name,
      );
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> checkAuthStatus() async {
    // لو الجلسة معروفة بالفعل (دخل للتو) مانرجعش نعمل Loading، عشان
    // الشريط العلوي مايقفزش لحالة «مش مسجل» للحظة.
    if (state is AuthAuthenticated) {
      await _loadCurrentUser();
      return;
    }
    emit(AuthLoading());
    await _loadCurrentUser();
  }

  @override
  Future<void> close() {
    _authStateSubscription?.cancel();
    return super.close();
  }
}
