import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../students/data/models/student_model.dart';
import '../models/qr_code_model.dart';

abstract class QRAuthRemoteDataSource {
  Future<QRCodeModel> generateStudentQRCode(String studentId);
  Future<StudentModel?> validateQRCode(String qrData);
  Future<void> bindDeviceToStudent({
    required String studentId,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  });
  Future<bool> isDeviceAlreadyBound(String studentId, String deviceId);
  Future<List<DeviceBindingModel>> getStudentDevices(String studentId);
  Future<void> unbindDevice(String studentId, String deviceId);
  Future<User> signInWithQRCode({
    required String qrData,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  });
  Future<StudentModel?> getStudentByCode(String studentCode);
  Future<User> signInWithStudentCode({
    required String studentCode,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
    required bool rememberDevice,
  });
}

class QRAuthRemoteDataSourceImpl implements QRAuthRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  QRAuthRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  @override
  Future<QRCodeModel> generateStudentQRCode(String studentId) async {
    // This method is deprecated - students use their studentCode directly as QR
    // No need to generate separate QR codes
    throw UnimplementedError('Use studentCode directly as QR code');
  }

  @override
  Future<StudentModel?> validateQRCode(String qrData) async {
    try {
      debugPrint('🔍 Validating QR Code: "$qrData"');
      
      // Clean the QR data (remove spaces, trim)
      String cleanedQrData = qrData.trim();
      
      // Check if QR data contains pipe separator (old format: uuid|name|code)
      if (cleanedQrData.contains('|')) {
        final parts = cleanedQrData.split('|');
        // The last part is always the student code
        cleanedQrData = parts.last.trim();
        debugPrint('📋 Extracted student code from QR: "$cleanedQrData"');
      }
      
      debugPrint('🧹 Cleaned QR Data: "$cleanedQrData"');
      
      // Since document ID is now the studentCode, we can directly get it
      final studentDoc = await firestore
          .collection('students')
          .doc(cleanedQrData)
          .get();

      if (studentDoc.exists) {
        final student = StudentModel.fromFirestore(studentDoc);
        debugPrint('✅ Student found: ${student.name} (Code: ${student.studentCode})');
        return student;
      }

      debugPrint('❌ Student not found with code: $cleanedQrData');
      return null;
    } catch (e) {
      debugPrint('❌ Error validating QR: $e');
      rethrow;
    }
  }

  @override
  Future<void> bindDeviceToStudent({
    required String studentId,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  }) async {
    try {
      final binding = DeviceBindingModel(
        studentId: studentId,
        deviceId: deviceId,
        deviceName: deviceName,
        deviceModel: deviceModel,
        platform: platform,
        boundAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
        isActive: true,
      );

      final docId = '${studentId}_$deviceId';

      await firestore
          .collection('device_bindings')
          .doc(docId)
          .set(binding.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<bool> isDeviceAlreadyBound(String studentId, String deviceId) async {
    try {
      final docId = '${studentId}_$deviceId';
      final doc =
          await firestore.collection('device_bindings').doc(docId).get();

      if (!doc.exists) {
        return false;
      }

      final binding = DeviceBindingModel.fromFirestore(doc);
      return binding.isActive;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<DeviceBindingModel>> getStudentDevices(String studentId) async {
    try {
      final snapshot = await firestore
          .collection('device_bindings')
          .where('studentId', isEqualTo: studentId)
          .where('isActive', isEqualTo: true)
          .orderBy('boundAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => DeviceBindingModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> unbindDevice(String studentId, String deviceId) async {
    try {
      final docId = '${studentId}_$deviceId';
      await firestore.collection('device_bindings').doc(docId).update({
        'isActive': false,
        'unboundAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<User> signInWithQRCode({
    required String qrData,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  }) async {
    try {
      // Step 1: Validate QR code
      final student = await validateQRCode(qrData);

      if (student == null) {
        throw Exception('Invalid QR code');
      }

      // Step 2: ✅ CHECK IF STUDENT ALREADY HAS A BOUND DEVICE
      final existingBindings = await firestore
          .collection('device_bindings')
          .where('studentId', isEqualTo: student.id)
          .where('isActive', isEqualTo: true)
          .limit(1)  // ✅ OPTIMIZATION: We only need to check if one exists
          .get();

      // If student has a bound device and it's NOT this device, REJECT
      if (existingBindings.docs.isNotEmpty) {
        final existingDevice = DeviceBindingModel.fromFirestore(existingBindings.docs.first);
        
        if (existingDevice.deviceId != deviceId) {
          debugPrint('❌ Device already bound: ${existingDevice.deviceId}');
          debugPrint('❌ Trying to login from: $deviceId');
          throw Exception(
            'هذا الحساب مرتبط بجهاز آخر!\n'
            'الجهاز المسجل: ${existingDevice.deviceName}\n'
            'لا يمكنك استخدام نفس الحساب على أكثر من جهاز.'
          );
        }
        
        debugPrint('✅ Same device logging in again: $deviceId');
      } else {
        debugPrint('✅ First time login - binding to device: $deviceId');
      }

      // Step 3: Check if student already has a user account
      final existingUserQuery = await firestore
          .collection('users')
          .where('studentId', isEqualTo: student.id)
          .where('role', isEqualTo: 'student')
          .limit(1)
          .get();

      User firebaseUser;
      String userDocId;

      if (existingUserQuery.docs.isNotEmpty) {
        // Student already has a user account - reuse it
        userDocId = existingUserQuery.docs.first.id;
        debugPrint('♻️ Reusing existing user account: $userDocId');
        
        // Sign in with custom token using the existing UID
        // Note: We'll use anonymous sign-in but track in Firestore
        final userCredential = await firebaseAuth.signInAnonymously();
        firebaseUser = userCredential.user!;
        
        // Update the user document with new anonymous UID mapping
        await firestore.collection('users').doc(userDocId).update({
          'currentAuthUid': firebaseUser.uid,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'deviceId': deviceId,
        });
      } else {
        // First time login - create new user account
        debugPrint('🆕 Creating new user account for student: ${student.id}');
        
        final userCredential = await firebaseAuth.signInAnonymously();
        firebaseUser = userCredential.user!;
        
        // Use studentCode as the user document ID for consistency
        userDocId = student.studentCode;
        
        await firestore.collection('users').doc(userDocId).set({
          'studentId': student.id,
          'studentCode': student.studentCode,
          'role': 'student',
          'email': student.phone,
          'name': student.name,
          'deviceId': deviceId,
          'phoneNumber': student.phone,
          'isActive': true,
          'rememberDevice': true,
          'currentAuthUid': firebaseUser.uid,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Step 4: Update display name
      await firebaseUser.updateDisplayName(student.name);

      // Step 5: Update/create device binding (only if it's the first device OR same device)
      final deviceBindingId = '${student.id}_$deviceId';
      await firestore.collection('device_bindings').doc(deviceBindingId).set({
        'studentId': student.id,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'deviceModel': deviceModel,
        'platform': platform,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'boundAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return firebaseUser;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<StudentModel?> getStudentByCode(String studentCode) async {
    try {
      // Since document ID is now the studentCode, directly get it
      final doc = await firestore
          .collection('students')
          .doc(studentCode.trim())
          .get();

      if (!doc.exists) {
        return null;
      }

      return StudentModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<User> signInWithStudentCode({
    required String studentCode,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
    required bool rememberDevice,
  }) async {
    try {
      // Step 1: Get student
      final student = await getStudentByCode(studentCode);

      if (student == null) {
        throw Exception('Invalid student code');
      }

      // Step 2: ✅ CHECK IF STUDENT ALREADY HAS A BOUND DEVICE
      final existingBindings = await firestore
          .collection('device_bindings')
          .where('studentId', isEqualTo: student.id)
          .where('isActive', isEqualTo: true)
          .limit(1)  // ✅ OPTIMIZATION: We only need to check if one exists
          .get();

      // If student has a bound device and it's NOT this device, REJECT
      if (existingBindings.docs.isNotEmpty) {
        final existingDevice = DeviceBindingModel.fromFirestore(existingBindings.docs.first);
        
        if (existingDevice.deviceId != deviceId) {
          debugPrint('❌ Device already bound: ${existingDevice.deviceId}');
          debugPrint('❌ Trying to login from: $deviceId');
          throw Exception(
            'هذا الحساب مرتبط بجهاز آخر!\n'
            'الجهاز المسجل: ${existingDevice.deviceName}\n'
            'لا يمكنك استخدام نفس الحساب على أكثر من جهاز.'
          );
        }
        
        debugPrint('✅ Same device logging in again: $deviceId');
      } else {
        debugPrint('✅ First time login - binding to device: $deviceId');
      }

      // Step 3: Check if student already has a user account
      final existingUserQuery = await firestore
          .collection('users')
          .where('studentId', isEqualTo: student.id)
          .where('role', isEqualTo: 'student')
          .limit(1)
          .get();

      User firebaseUser;
      String userDocId;

      if (existingUserQuery.docs.isNotEmpty) {
        // Student already has a user account - reuse it
        userDocId = existingUserQuery.docs.first.id;
        debugPrint('♻️ Reusing existing user account: $userDocId');
        
        final userCredential = await firebaseAuth.signInAnonymously();
        firebaseUser = userCredential.user!;
        
        // Update the user document
        await firestore.collection('users').doc(userDocId).update({
          'currentAuthUid': firebaseUser.uid,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'deviceId': rememberDevice ? deviceId : null,
        });
      } else {
        // First time login - create new user account
        debugPrint('🆕 Creating new user account for student: ${student.id}');
        
        final userCredential = await firebaseAuth.signInAnonymously();
        firebaseUser = userCredential.user!;
        
        // Use studentCode as the user document ID
        userDocId = student.studentCode;
        
        await firestore.collection('users').doc(userDocId).set({
          'studentId': student.id,
          'studentCode': student.studentCode,
          'role': 'student',
          'email': student.phone,
          'name': student.name,
          'deviceId': rememberDevice ? deviceId : null,
          'phoneNumber': student.phone,
          'isActive': true,
          'currentAuthUid': firebaseUser.uid,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Step 4: Update display name
      await firebaseUser.updateDisplayName(student.name);

      // Step 5: Update/create device binding (always bind, not just if remember)
      final deviceBindingId = '${student.id}_$deviceId';
      await firestore.collection('device_bindings').doc(deviceBindingId).set({
        'studentId': student.id,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'deviceModel': deviceModel,
        'platform': platform,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'boundAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return firebaseUser;
    } catch (e) {
      rethrow;
    }
  }
}
