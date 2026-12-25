import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/student_profile_model.dart';
import '../models/teacher_profile_model.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<({UserModel? user, Failure? failure})> signInWithGoogle();

  Future<({UserModel? user, Failure? failure})> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<({UserModel? user, Failure? failure})> signInWithStudentCode(
    String studentCode,
    bool bindDevice,
  );

  Future<({UserModel? user, Failure? failure})> signInWithQRCode(String qrData);

  Future<({UserModel? user, Failure? failure})> createTeacherAccountByAdmin({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String createdByAdminId,
  });

  Future<({Failure? failure})> signOut();

  Future<({UserModel? user, Failure? failure})> getCurrentUser();

  Future<({TeacherProfileModel? profile, Failure? failure})> getTeacherProfile(
    String userId,
  );

  Future<({StudentProfileModel? profile, Failure? failure})> getStudentProfile(
    String userId,
  );

  Future<bool> isAdmin(String email);

  Stream<User?> get authStateChanges;
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<({UserModel? user, Failure? failure})> signInWithGoogle() async {
    if (!await networkInfo.isConnected) {
      return (
        user: null,
        failure: const NetworkFailure('لا يوجد اتصال بالإنترنت')
      );
    }

    try {
      // Step 1: Perform Google Sign-In
      final userModel = await remoteDataSource.signInWithGoogle();
      final email = userModel.email;

      // Step 2: Check if user is Admin first
      final isAdminUser = await remoteDataSource.isAdmin(email);

      if (isAdminUser) {
        // User is admin - create admin user model
        final now = DateTime.now();
        final adminUser = UserModel(
          id: userModel.id,
          email: email,
          name: userModel.name,
          role: UserRole.admin,
          phoneNumber: userModel.phoneNumber,
          profileImageUrl: userModel.profileImageUrl,
          createdAt: userModel.createdAt,
          updatedAt: now,
          lastLoginAt: now,
          isActive: true,
        );

        // Cache admin data locally
        await localDataSource.cacheUser(adminUser);

        return (user: adminUser, failure: null);
      }

      // Step 3: Whitelist Check - verify teacher is authorized
      final isWhitelisted = await remoteDataSource.isTeacherWhitelisted(email);

      if (!isWhitelisted) {
        // Not whitelisted - sign out and return error
        await remoteDataSource.signOut();
        return (
          user: null,
          failure: const AuthFailure('غير مصرح لك بالدخول كمدرس')
        );
      }

      // Step 4: Fetch Teacher Profile
      final teacherProfile = await remoteDataSource.getTeacherByEmail(email);

      if (teacherProfile == null) {
        // Profile not found - sign out and return error
        await remoteDataSource.signOut();
        return (
          user: null,
          failure: const AuthFailure('فشل تحميل بيانات المدرس')
        );
      }

      // Step 5: Convert TeacherProfileModel to UserModel
      final now = DateTime.now();
      final user = UserModel(
        id: teacherProfile.userId,
        email: teacherProfile.email,
        name: teacherProfile.name,
        role: UserRole.teacher,
        phoneNumber: teacherProfile.phoneNumber,
        profileImageUrl: teacherProfile.profileImageUrl,
        createdAt: teacherProfile.createdAt,
        updatedAt: now,
        lastLoginAt: now,
        isActive: teacherProfile.isActive,
      );

      // Step 6: Cache user data locally
      await localDataSource.cacheUser(user);

      return (user: user, failure: null);
    } on FirebaseException catch (e) {
      // Firestore errors during whitelist check or profile fetch
      await remoteDataSource.signOut();
      return (
        user: null,
        failure: AuthFailure(
            'خطأ في التحقق: ${e.message ?? "يرجى المحاولة مرة أخرى"}')
      );
    } on AuthException catch (e) {
      // Auth-specific errors (Google Sign-In cancelled, etc.)
      await remoteDataSource.signOut();
      return (user: null, failure: AuthFailure(e.message));
    } on SocketException {
      // Network errors
      await remoteDataSource.signOut();
      return (
        user: null,
        failure: const NetworkFailure('خطأ في الاتصال. يرجى التحقق من الإنترنت')
      );
    } catch (e) {
      // Unknown errors
      await remoteDataSource.signOut();
      return (
        user: null,
        failure: const ServerFailure('خطأ في التحقق. يرجى المحاولة مرة أخرى')
      );
    }
  }

  @override
  Future<({UserModel? user, Failure? failure})> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (!await networkInfo.isConnected) {
      return (
        user: null,
        failure: const NetworkFailure('لا يوجد اتصال بالإنترنت')
      );
    }

    try {
      // Step 1: Sign in with Firebase Auth
      final userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) {
        return (user: null, failure: const AuthFailure('فشل تسجيل الدخول'));
      }

      final firebaseUser = userCredential.user!;

      // Step 2: Check if user is Admin
      final isAdminUser = await remoteDataSource.isAdmin(email);

      if (isAdminUser) {
        final now = DateTime.now();
        final adminUser = UserModel(
          id: firebaseUser.uid,
          email: email,
          name: firebaseUser.displayName ?? 'Admin',
          role: UserRole.admin,
          phoneNumber: firebaseUser.phoneNumber ?? '',
          profileImageUrl: firebaseUser.photoURL,
          createdAt: now,
          updatedAt: now,
          lastLoginAt: now,
          isActive: true,
        );

        await localDataSource.cacheUser(adminUser);
        return (user: adminUser, failure: null);
      }

      // Step 3: Check if teacher is whitelisted
      final isWhitelisted = await remoteDataSource.isTeacherWhitelisted(email);

      if (!isWhitelisted) {
        await remoteDataSource.signOut();
        return (
          user: null,
          failure: const AuthFailure(
              'أنت لست مدرساً مسجلاً. تواصل مع الإدارة للحصول على صلاحية الدخول.')
        );
      }

      // Step 4: Fetch Teacher Profile
      final teacherProfile = await remoteDataSource.getTeacherByEmail(email);

      if (teacherProfile == null) {
        await remoteDataSource.signOut();
        return (
          user: null,
          failure: const AuthFailure('فشل تحميل بيانات المدرس')
        );
      }

      // Step 5: Create UserModel
      final now = DateTime.now();
      final user = UserModel(
        id: teacherProfile.userId,
        email: teacherProfile.email,
        name: teacherProfile.name,
        role: UserRole.teacher,
        phoneNumber: teacherProfile.phoneNumber,
        profileImageUrl: teacherProfile.profileImageUrl,
        createdAt: teacherProfile.createdAt,
        updatedAt: now,
        lastLoginAt: now,
        isActive: teacherProfile.isActive,
      );

      // Step 6: Cache locally
      await localDataSource.cacheUser(user);

      return (user: user, failure: null);
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'البريد الإلكتروني غير مسجل';
          break;
        case 'wrong-password':
          message = 'كلمة المرور غير صحيحة';
          break;
        case 'invalid-email':
          message = 'البريد الإلكتروني غير صحيح';
          break;
        case 'user-disabled':
          message = 'هذا الحساب معطل';
          break;
        case 'too-many-requests':
          message = 'محاولات كثيرة. حاول لاحقاً';
          break;
        default:
          message = 'خطأ في تسجيل الدخول: ${e.message}';
      }
      return (user: null, failure: AuthFailure(message));
    } on FirebaseException catch (e) {
      return (
        user: null,
        failure: AuthFailure(
            'خطأ في التحقق: ${e.message ?? "يرجى المحاولة مرة أخرى"}')
      );
    } catch (e) {
      return (
        user: null,
        failure:
            const ServerFailure('خطأ في تسجيل الدخول. يرجى المحاولة مرة أخرى')
      );
    }
  }

  @override
  Future<({UserModel? user, Failure? failure})> signInWithStudentCode(
    String studentCode,
    bool bindDevice,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        user: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      String? deviceId;
      if (bindDevice) {
        deviceId = await remoteDataSource.getDeviceId();
      }

      final user = await remoteDataSource.signInWithStudentCode(
        studentCode,
        deviceId,
      );

      // Cache user data locally
      await localDataSource.cacheUser(user);

      return (user: user, failure: null);
    } on AuthException catch (e) {
      return (user: null, failure: AuthFailure(e.message));
    } catch (e) {
      return (user: null, failure: const ServerFailure('Sign in failed'));
    }
  }

  @override
  Future<({UserModel? user, Failure? failure})> signInWithQRCode(
    String qrData,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        user: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final deviceId = await remoteDataSource.getDeviceId();
      final user = await remoteDataSource.signInWithQRCode(qrData, deviceId);

      // Cache user data locally
      await localDataSource.cacheUser(user);

      return (user: user, failure: null);
    } on AuthException catch (e) {
      return (user: null, failure: AuthFailure(e.message));
    } catch (e) {
      return (user: null, failure: const ServerFailure('QR login failed'));
    }
  }

  @override
  Future<({UserModel? user, Failure? failure})> createTeacherAccountByAdmin({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String createdByAdminId,
  }) async {
    if (!await networkInfo.isConnected) {
      return (
        user: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final user = await remoteDataSource.createTeacherAccountByAdmin(
        email: email,
        name: name,
        phoneNumber: phoneNumber,
        password: password,
        createdByAdminId: createdByAdminId,
      );

      return (user: user, failure: null);
    } on AuthException catch (e) {
      return (user: null, failure: AuthFailure(e.message));
    } catch (e) {
      return (
        user: null,
        failure: const ServerFailure('Account creation failed')
      );
    }
  }

  @override
  Future<bool> isAdmin(String email) async {
    return await remoteDataSource.isAdmin(email);
  }

  @override
  Future<({Failure? failure})> signOut() async {
    try {
      await remoteDataSource.signOut();
      // Clear cached user data on sign out
      await localDataSource.clearCache();
      return (failure: null);
    } catch (e) {
      return (failure: const ServerFailure('Sign out failed'));
    }
  }

  @override
  Future<({UserModel? user, Failure? failure})> getCurrentUser() async {
    try {
      if (await networkInfo.isConnected) {
        try {
          final user = await remoteDataSource.getCurrentUser();
          if (user != null) {
            await localDataSource.cacheUser(user);
            return (user: user, failure: null);
          }
          // فيه جلسة Firebase شغالة لكن بيانات المستخدم مش موجودة —
          // بنرجع المحفوظ محليًا بدل ما نوديه لشاشة الدخول.
          final cached = await localDataSource.getCachedUser();
          if (cached != null && FirebaseAuth.instance.currentUser != null) {
            return (user: cached, failure: null);
          }
          return (user: null, failure: null);
        } catch (e) {
          // فشل مؤقت (شبكة/Firestore) — الكاش أفضل من طرد المستخدم
          final cachedUser = await localDataSource.getCachedUser();
          if (cachedUser != null) {
            return (user: cachedUser, failure: null);
          }
          rethrow;
        }
      } else {
        // No internet - load from cache
        final cachedUser = await localDataSource.getCachedUser();
        if (cachedUser != null) {
          return (user: cachedUser, failure: null);
        }
        return (
          user: null,
          failure: const NetworkFailure(
              'لا يوجد اتصال بالإنترنت ولا توجد بيانات محفوظة')
        );
      }
    } catch (e) {
      final cachedUser = await localDataSource.getCachedUser();
      if (cachedUser != null) {
        return (user: cachedUser, failure: null);
      }
      return (user: null, failure: const ServerFailure('Failed to get user'));
    }
  }

  @override
  Future<({TeacherProfileModel? profile, Failure? failure})> getTeacherProfile(
    String userId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        profile: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final profile = await remoteDataSource.getTeacherProfile(userId);
      return (profile: profile, failure: null);
    } catch (e) {
      return (
        profile: null,
        failure: const ServerFailure('Failed to load profile')
      );
    }
  }

  @override
  Future<({StudentProfileModel? profile, Failure? failure})> getStudentProfile(
    String userId,
  ) async {
    if (!await networkInfo.isConnected) {
      return (
        profile: null,
        failure: const NetworkFailure('No internet connection')
      );
    }

    try {
      final profile = await remoteDataSource.getStudentProfile(userId);
      return (profile: profile, failure: null);
    } catch (e) {
      return (
        profile: null,
        failure: const ServerFailure('Failed to load profile')
      );
    }
  }

  @override
  Stream<User?> get authStateChanges => remoteDataSource.authStateChanges;
}
