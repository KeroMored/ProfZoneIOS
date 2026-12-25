import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/logger.dart';
import '../models/student_profile_model.dart';
import '../models/teacher_profile_model.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> signInWithGoogle();
  Future<UserModel> signInWithStudentCode(String studentCode, String? deviceId);
  Future<UserModel> signInWithQRCode(String qrData, String deviceId);
  Future<UserModel> createTeacherAccountByAdmin({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String createdByAdminId,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  });
  Future<void> signOut();
  Future<UserModel?> getCurrentUser();
  Future<TeacherProfileModel?> getTeacherProfile(String userId);
  Future<StudentProfileModel?> getStudentProfile(String userId);
  Future<void> updateLastLogin(String userId, String? deviceId);
  Future<String> getDeviceId();
  Future<bool> isAdmin(String email);
  Future<bool> isTeacherWhitelisted(String email);
  Future<TeacherProfileModel?> getTeacherByEmail(String email);
  Stream<User?> get authStateChanges;
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;
  final GoogleSignIn googleSignIn;

  // Admin email constant
  static const String adminEmail = 'kerolesmored@gmail.com';

  AuthRemoteDataSourceImpl({
    required this.firebaseAuth,
    required this.firestore,
    GoogleSignIn? googleSignIn,
  }) : googleSignIn = googleSignIn ?? GoogleSignIn();

  @override
  Future<bool> isAdmin(String email) async {
    return email.toLowerCase() == adminEmail.toLowerCase();
  }

  @override
  Future<UserModel> signInWithGoogle() async {
    try {
      // Trigger the Google Sign-In flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        throw const AuthException('Google sign-in cancelled');
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential =
          await firebaseAuth.signInWithCredential(credential);

      if (userCredential.user == null) {
        throw const AuthException('Sign in failed');
      }

      final userId = userCredential.user!.uid;
      final email = userCredential.user!.email!;
      final displayName = userCredential.user!.displayName ?? 'User';

      // Check if admin
      final isAdminUser = await isAdmin(email);

      // Check if user exists in Firestore
      final userDoc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .get();

      UserModel user;

      if (userDoc.exists) {
        // Existing user - update last login
        user = UserModel.fromFirestore(userDoc);

        if (!user.isActive) {
          await signOut();
          throw const AuthException(
              'Account is inactive. Please contact support.');
        }

        await updateLastLogin(userId, null);
      } else {
        // New user - check if teacher was added by admin
        final teacherQuery = await firestore
            .collection(FirebaseConstants.teachersCollection)
            .where('email', isEqualTo: email)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();

        if (teacherQuery.docs.isNotEmpty) {
          // Teacher exists - migrate data to new userId-based document
          final oldTeacherDoc = teacherQuery.docs.first;
          final teacherData = oldTeacherDoc.data();
          final now = DateTime.now();

          user = UserModel(
            id: userId,
            email: email,
            name: teacherData['name'] ?? displayName,
            role: UserRole.teacher,
            phoneNumber: teacherData['phoneNumber'] ?? '',
            createdAt: now,
            updatedAt: now,
            isActive: true,
          );

          // Use batch write to create user and teacher documents
          final batch = firestore.batch();

          // Create user document
          batch.set(
            firestore.collection(FirebaseConstants.usersCollection).doc(userId),
            user.toFirestore(),
          );

          // Create new teacher document with userId as ID (copy all data from old doc)
          final newTeacherData = Map<String, dynamic>.from(teacherData);
          newTeacherData['userId'] = userId;
          newTeacherData['updatedAt'] = FieldValue.serverTimestamp();

          // Initialize stats if not present
          if (!newTeacherData.containsKey('stats')) {
            newTeacherData['stats'] = {
              'totalStudents': 0,
              'totalGroups': 0,
              'todayAttendance': 0,
              'pendingPayments': 0,
              'pendingHomework': 0,
              'totalSessions': 0,
              'monthlyRevenue': 0.0,
              'attendanceRate': 0.0,
            };
          }

          batch.set(
            firestore
                .collection(FirebaseConstants.teachersCollection)
                .doc(userId),
            newTeacherData,
          );

          // Delete old teacher document (if it has a different ID)
          if (oldTeacherDoc.id != userId) {
            batch.delete(oldTeacherDoc.reference);
          }

          await batch.commit();

          AppLogger.info('Teacher migrated to userId-based document: $userId');
        } else if (isAdminUser) {
          // Create admin account
          final now = DateTime.now();

          user = UserModel(
            id: userId,
            email: email,
            name: displayName,
            role: UserRole.admin,
            phoneNumber: '',
            createdAt: now,
            updatedAt: now,
            isActive: true,
          );

          await firestore
              .collection(FirebaseConstants.usersCollection)
              .doc(userId)
              .set(user.toFirestore());

          AppLogger.info('Admin account created: $userId');
        } else {
          // Not authorized
          await signOut();
          throw const AuthException(
            'Access denied. Only admin can create accounts.\nPlease contact admin to add you as a teacher.',
          );
        }
      }

      return user;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Firebase Auth error during Google sign-in', e);
      throw AuthException(_getAuthErrorMessage(e.code));
    } on AuthException {
      rethrow;
    } catch (e) {
      AppLogger.error('Failed to sign in with Google', e);
      throw AuthException(e.toString());
    }
  }

  @override
  Future<UserModel> signInWithStudentCode(
    String studentCode,
    String? deviceId,
  ) async {
    try {
      final studentsQuery = await firestore
          .collection(FirebaseConstants.studentsCollection)
          .where('studentCode', isEqualTo: studentCode)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (studentsQuery.docs.isEmpty) {
        throw const AuthException('Invalid student code');
      }

      final studentProfile = studentsQuery.docs.first;
      final userId = studentProfile.data()['userId'] as String;

      final userDoc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists || !(userDoc.data()?['isActive'] ?? false)) {
        throw const AuthException('Student account not found or inactive');
      }

      final user = UserModel.fromFirestore(userDoc);

      // Check device binding if deviceId is provided
      if (deviceId != null &&
          user.deviceId != null &&
          user.deviceId != deviceId) {
        throw const AuthException(
          'This account is bound to another device. Please contact your teacher.',
        );
      }

      // Sign in with custom token (requires Cloud Function)
      // For now, we'll update the user doc and return
      await updateLastLogin(userId, deviceId);

      return user;
    } catch (e) {
      if (e is AuthException) rethrow;
      AppLogger.error('Failed to sign in with student code', e);
      throw AuthException(e.toString());
    }
  }

  @override
  Future<UserModel> signInWithQRCode(String qrData, String deviceId) async {
    try {
      // Parse QR data: mallawi_login:userId:userType:timestamp
      final parts = qrData.split(':');
      if (parts.length != 4 || parts[0] != 'mallawi_login') {
        throw const AuthException('Invalid QR code');
      }

      final userId = parts[1];
      final userType = parts[2];
      final timestamp = int.tryParse(parts[3]);

      if (timestamp == null) {
        throw const AuthException('Invalid QR code format');
      }

      // Check if QR code is expired (5 minutes validity)
      final now = DateTime.now().millisecondsSinceEpoch;
      final difference = now - timestamp;
      final minutes = difference / (1000 * 60);

      if (minutes > 5) {
        throw const AuthException(
            'QR code expired. Please generate a new one.');
      }

      // Verify user type is student
      if (userType != 'student') {
        throw const AuthException('Invalid QR code type');
      }

      final userDoc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists || !(userDoc.data()?['isActive'] ?? false)) {
        throw const AuthException('Student account not found or inactive');
      }

      final user = UserModel.fromFirestore(userDoc);

      // Check device binding
      if (user.deviceId != null && user.deviceId != deviceId) {
        throw const AuthException(
          'This account is bound to another device. Please contact your teacher.',
        );
      }

      await updateLastLogin(userId, deviceId);

      return user;
    } catch (e) {
      if (e is AuthException) rethrow;
      AppLogger.error('Failed to sign in with QR code', e);
      throw AuthException(e.toString());
    }
  }

  @override
  Future<UserModel> createTeacherAccountByAdmin({
    required String email,
    required String name,
    required String phoneNumber,
    required String password,
    required String createdByAdminId,
    String? instapayNumber,
    String? orangeCashNumber,
    String? vodafoneCashNumber,
  }) async {
    try {
      // Verify the creator is admin by checking the email directly
      final adminEmail = firebaseAuth.currentUser?.email;

      if (adminEmail == null) {
        throw const AuthException('No user is currently logged in');
      }

      final isAdminUser = await isAdmin(adminEmail);

      if (!isAdminUser) {
        throw const AuthException('Only admin can create teacher accounts');
      }

      // Check if email already exists in Firestore
      final existingUsers = await firestore
          .collection(FirebaseConstants.usersCollection)
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();

      if (existingUsers.docs.isNotEmpty) {
        throw const AuthException('Email already registered');
      }

      // Step 1: Create Firebase Auth account with email and password
      final UserCredential userCredential =
          await firebaseAuth.createUserWithEmailAndPassword(
        email: email.toLowerCase(),
        password: password,
      );

      if (userCredential.user == null) {
        throw const AuthException('Failed to create authentication account');
      }

      final userId = userCredential.user!.uid;
      final now = DateTime.now();

      // Step 2: Create user document in Firestore with payment numbers
      final userData = UserModel(
        id: userId,
        email: email.toLowerCase(),
        name: name,
        role: UserRole.teacher,
        phoneNumber: phoneNumber,
        createdAt: now,
        updatedAt: now,
        isActive: true,
        instapayNumber: instapayNumber,
        orangeCashNumber: orangeCashNumber,
        vodafoneCashNumber: vodafoneCashNumber,
      );

      await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .set(userData.toFirestore());

      // Step 3: Create teacher profile document
      final teacherProfile = TeacherProfileModel(
        id: userId,
        userId: userId,
        name: name,
        email: email.toLowerCase(),
        phoneNumber: phoneNumber,
        createdAt: now,
        updatedAt: now,
        isActive: true,
        isVerified: true, // Pre-verified by admin
      );

      await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(userId)
          .set(teacherProfile.toFirestore());

      AppLogger.info(
          'Teacher account created by admin with Firebase Auth: $userId');
      return userData;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Firebase Auth error during teacher account creation', e);
      throw AuthException(_getAuthErrorMessage(e.code));
    } on AuthException {
      rethrow;
    } catch (e) {
      AppLogger.error('Failed to create teacher account', e);
      throw AuthException(e.toString());
    }
  }

  @override
  Future<TeacherProfileModel?> getTeacherProfile(String userId) async {
    try {
      final doc = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .doc(userId)
          .get();

      if (!doc.exists) return null;

      return TeacherProfileModel.fromFirestore(doc);
    } catch (e) {
      AppLogger.error('Failed to get teacher profile', e);
      return null;
    }
  }

  @override
  Future<StudentProfileModel?> getStudentProfile(String userId) async {
    try {
      final studentsQuery = await firestore
          .collection(FirebaseConstants.studentsCollection)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (studentsQuery.docs.isEmpty) return null;

      return StudentProfileModel.fromFirestore(studentsQuery.docs.first);
    } catch (e) {
      AppLogger.error('Failed to get student profile', e);
      return null;
    }
  }

  @override
  Future<void> updateLastLogin(String userId, String? deviceId) async {
    try {
      final updateData = <String, dynamic>{
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (deviceId != null) {
        updateData['deviceId'] = deviceId;
      }

      await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .update(updateData);

      AppLogger.info('Last login updated for user: $userId');
    } catch (e) {
      AppLogger.error('Failed to update last login', e);
    }
  }

  @override
  Future<String> getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'unknown_ios';
      } else {
        return 'unknown_platform';
      }
    } catch (e) {
      AppLogger.error('Failed to get device ID', e);
      return 'unknown_device';
    }
  }

  @override
  Future<bool> isTeacherWhitelisted(String email) async {
    try {
      final querySnapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      AppLogger.error('Failed to check teacher whitelist', e);
      throw AuthException('خطأ في التحقق. يرجى المحاولة مرة أخرى');
    }
  }

  @override
  Future<TeacherProfileModel?> getTeacherByEmail(String email) async {
    try {
      final querySnapshot = await firestore
          .collection(FirebaseConstants.teachersCollection)
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return TeacherProfileModel.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      AppLogger.error('Failed to get teacher by email', e);
      throw AuthException('خطأ في التحقق. يرجى المحاولة مرة أخرى');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await Future.wait([
        firebaseAuth.signOut(),
        googleSignIn.signOut(),
      ]);
      AppLogger.info('User signed out successfully');
    } catch (e) {
      AppLogger.error('Error during sign out', e);
      throw AuthException(e.toString());
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      // currentUser ممكن يبقى null للحظة قبل ما Firebase يرجّع الجلسة
      // المحفوظة على الجهاز، فبنستنى أول قيمة من authStateChanges.
      var currentUser = firebaseAuth.currentUser;
      if (currentUser == null) {
        try {
          currentUser = await firebaseAuth
              .authStateChanges()
              .first
              .timeout(const Duration(seconds: 5));
        } catch (_) {
          currentUser = firebaseAuth.currentUser;
        }
      }
      if (currentUser == null) return null;

      // 1) مدرس/أدمن: مستند users/{uid}
      final userDoc = await firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(currentUser.uid)
          .get();

      if (userDoc.exists) {
        return UserModel.fromFirestore(userDoc);
      }

      // 2) طالب: anonymous uid مربوط بـ currentAuthUid
      final studentQuery = await firestore
          .collection(FirebaseConstants.usersCollection)
          .where('currentAuthUid', isEqualTo: currentUser.uid)
          .where('role', isEqualTo: 'student')
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        return UserModel.fromFirestore(studentQuery.docs.first);
      }

      final email = currentUser.email;
      if (email != null && email.isNotEmpty) {
        // 3) مستند users بالـ email (حسابات الـ doc id بتاعها مش الـ uid)
        final byEmail = await firestore
            .collection(FirebaseConstants.usersCollection)
            .where('email', isEqualTo: email.toLowerCase())
            .limit(1)
            .get();

        if (byEmail.docs.isNotEmpty) {
          return UserModel.fromFirestore(byEmail.docs.first);
        }

        // 4) المدرس من مجموعة teachers — الجلسة موجودة والبروفايل موجود
        final teacher = await getTeacherByEmail(email);
        if (teacher != null) {
          final now = DateTime.now();
          return UserModel(
            id: teacher.userId.isNotEmpty ? teacher.userId : currentUser.uid,
            email: teacher.email,
            name: teacher.name,
            role: UserRole.teacher,
            phoneNumber: teacher.phoneNumber,
            profileImageUrl: teacher.profileImageUrl,
            createdAt: teacher.createdAt,
            updatedAt: now,
            lastLoginAt: now,
            isActive: teacher.isActive,
          );
        }
      }

      return null;
    } catch (e) {
      throw AuthException(e.toString());
    }
  }

  @override
  Stream<User?> get authStateChanges => firebaseAuth.authStateChanges();

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Wrong password provided';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This user account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'Network error. Please check your connection';
      default:
        return 'Authentication failed. Please try again';
    }
  }
}
