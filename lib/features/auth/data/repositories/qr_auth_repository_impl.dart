import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../students/data/models/student_model.dart';
import '../datasources/qr_auth_remote_datasource.dart';
import '../models/qr_code_model.dart';
import '../models/user_model.dart';

abstract class QRAuthRepository {
  Future<Either<Failure, QRCodeModel>> generateStudentQRCode(String studentId);
  Future<Either<Failure, StudentModel>> validateQRCode(String qrData);
  Future<Either<Failure, void>> bindDeviceToStudent({
    required String studentId,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  });
  Future<Either<Failure, bool>> isDeviceAlreadyBound(
    String studentId,
    String deviceId,
  );
  Future<Either<Failure, List<DeviceBindingModel>>> getStudentDevices(
    String studentId,
  );
  Future<Either<Failure, void>> unbindDevice(
    String studentId,
    String deviceId,
  );
  Future<Either<Failure, UserModel>> signInWithQRCode({
    required String qrData,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  });
  Future<Either<Failure, StudentModel>> getStudentByCode(String studentCode);
  Future<Either<Failure, UserModel>> signInWithStudentCode({
    required String studentCode,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
    required bool rememberDevice,
  });
}

class QRAuthRepositoryImpl implements QRAuthRepository {
  final QRAuthRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  final FirebaseFirestore firestore;

  QRAuthRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
    required this.firestore,
  });

  @override
  Future<Either<Failure, QRCodeModel>> generateStudentQRCode(
    String studentId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final qrCode = await remoteDataSource.generateStudentQRCode(studentId);
      return Right(qrCode);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to generate QR code'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, StudentModel>> validateQRCode(String qrData) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final student = await remoteDataSource.validateQRCode(qrData);
      if (student == null) {
        return const Left(AuthFailure('Invalid or expired QR code'));
      }
      return Right(student);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to validate QR code'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> bindDeviceToStudent({
    required String studentId,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.bindDeviceToStudent(
        studentId: studentId,
        deviceId: deviceId,
        deviceName: deviceName,
        deviceModel: deviceModel,
        platform: platform,
      );
      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to bind device'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isDeviceAlreadyBound(
    String studentId,
    String deviceId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final isBound = await remoteDataSource.isDeviceAlreadyBound(
        studentId,
        deviceId,
      );
      return Right(isBound);
    } catch (e) {
      return Right(false);
    }
  }

  @override
  Future<Either<Failure, List<DeviceBindingModel>>> getStudentDevices(
    String studentId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final devices = await remoteDataSource.getStudentDevices(studentId);
      return Right(devices);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to get devices'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> unbindDevice(
    String studentId,
    String deviceId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.unbindDevice(studentId, deviceId);
      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to unbind device'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserModel>> signInWithQRCode({
    required String qrData,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      // Step 1: Validate QR code and get student
      final student = await remoteDataSource.validateQRCode(qrData);
      if (student == null) {
        return const Left(AuthFailure('Invalid QR code'));
      }

      // Step 2: Sign in with Firebase Auth and create/update user document
      await remoteDataSource.signInWithQRCode(
        qrData: qrData,
        deviceId: deviceId,
        deviceName: deviceName,
        deviceModel: deviceModel,
        platform: platform,
      );
      
      // Step 3: Fetch the UserModel from Firestore using studentCode as document ID
      final userDoc = await firestore
          .collection('users')
          .doc(student.studentCode)
          .get();
      
      if (!userDoc.exists) {
        return const Left(AuthFailure('User data not found'));
      }
      
      final userModel = UserModel.fromFirestore(userDoc);
      
      // The Firebase Auth state change will be detected automatically
      // and trigger the AuthCubit listener
      return Right(userModel);
    } on FirebaseException catch (e) {
      return Left(AuthFailure(e.message ?? 'Failed to sign in with QR code'));
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, StudentModel>> getStudentByCode(
    String studentCode,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final student = await remoteDataSource.getStudentByCode(studentCode);
      if (student == null) {
        return const Left(AuthFailure('Invalid student code'));
      }
      return Right(student);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to get student'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserModel>> signInWithStudentCode({
    required String studentCode,
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    required String platform,
    required bool rememberDevice,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.signInWithStudentCode(
        studentCode: studentCode,
        deviceId: deviceId,
        deviceName: deviceName,
        deviceModel: deviceModel,
        platform: platform,
        rememberDevice: rememberDevice,
      );
      
      // Fetch the UserModel from Firestore using studentCode as document ID
      final userDoc = await firestore
          .collection('users')
          .doc(studentCode)
          .get();
      
      if (!userDoc.exists) {
        return const Left(AuthFailure('User data not found'));
      }
      
      final userModel = UserModel.fromFirestore(userDoc);
      
      // The Firebase Auth state change will be detected automatically
      return Right(userModel);
    } on FirebaseException catch (e) {
      return Left(AuthFailure(e.message ?? 'Failed to sign in with student code'));
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }
}
