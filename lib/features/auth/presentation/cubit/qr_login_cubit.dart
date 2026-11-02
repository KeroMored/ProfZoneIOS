import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/auth_local_datasource.dart';
import '../../data/repositories/qr_auth_repository_impl.dart';
import 'qr_login_state.dart';

class QRLoginCubit extends Cubit<QRLoginState> {
  final QRAuthRepository repository;
  final AuthLocalDataSource localDataSource;
  final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

  QRLoginCubit({
    required this.repository,
    required this.localDataSource,
  }) : super(QRLoginInitial());

  Future<Map<String, String>> _getDeviceInfo() async {
    String deviceId = '';
    String deviceName = '';
    String deviceModel = '';
    String platform = '';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceName = androidInfo.device;
        deviceModel = androidInfo.model;
        platform = 'android';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? '';
        deviceName = iosInfo.name;
        deviceModel = iosInfo.model;
        platform = 'ios';
      }
    } catch (e) {
      deviceId = DateTime.now().millisecondsSinceEpoch.toString();
      deviceName = 'Unknown Device';
      deviceModel = 'Unknown Model';
      platform = Platform.operatingSystem;
    }

    return {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'deviceModel': deviceModel,
      'platform': platform,
    };
  }

  Future<void> scanQRCode() async {
    emit(QRLoginScanning());
  }

  Future<void> validateQRCode(String qrData) async {
    if (isClosed) return;
    emit(QRCodeValidating());

    final result = await repository.validateQRCode(qrData);

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (student) => emit(QRCodeValidated(student)),
    );
  }

  Future<void> signInWithQRCode(String qrData) async {
    if (isClosed) return;
    emit(QRLoginLoading());

    final deviceData = await _getDeviceInfo();

    final result = await repository.signInWithQRCode(
      qrData: qrData,
      deviceId: deviceData['deviceId']!,
      deviceName: deviceData['deviceName']!,
      deviceModel: deviceData['deviceModel']!,
      platform: deviceData['platform']!,
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (user) async {
        // Cache user data locally for session persistence
        await localDataSource.cacheUser(user);
        if (!isClosed) {
          emit(QRLoginSuccess(user));
        }
      },
    );
  }

  Future<void> validateStudentCode(String studentCode) async {
    if (isClosed) return;
    emit(StudentCodeValidating());

    final result = await repository.getStudentByCode(studentCode);

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (student) => emit(StudentCodeValidated(student)),
    );
  }

  Future<void> signInWithStudentCode(
    String studentCode,
    bool rememberDevice,
  ) async {
    if (isClosed) return;
    emit(QRLoginLoading());

    final deviceData = await _getDeviceInfo();

    final result = await repository.signInWithStudentCode(
      studentCode: studentCode,
      deviceId: deviceData['deviceId']!,
      deviceName: deviceData['deviceName']!,
      deviceModel: deviceData['deviceModel']!,
      platform: deviceData['platform']!,
      rememberDevice: rememberDevice,
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (user) async {
        // Cache user data locally for session persistence
        await localDataSource.cacheUser(user);
        if (!isClosed) {
          emit(QRLoginSuccess(user));
        }
      },
    );
  }

  Future<void> generateQRCode(String studentId) async {
    if (isClosed) return;
    emit(QRLoginLoading());

    final result = await repository.generateStudentQRCode(studentId);

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (qrCode) => emit(QRCodeGenerated(qrCode)),
    );
  }

  Future<void> bindDevice(
    String studentId,
    String deviceId,
    String deviceName,
    String deviceModel,
    String platform,
  ) async {
    if (isClosed) return;
    emit(DeviceBindingLoading());

    final result = await repository.bindDeviceToStudent(
      studentId: studentId,
      deviceId: deviceId,
      deviceName: deviceName,
      deviceModel: deviceModel,
      platform: platform,
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (_) => emit(DeviceBindingSuccess()),
    );
  }

  Future<void> loadStudentDevices(String studentId) async {
    if (isClosed) return;
    emit(QRLoginLoading());

    final result = await repository.getStudentDevices(studentId);

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (devices) => emit(DevicesLoaded(devices)),
    );
  }

  Future<void> unbindDevice(String studentId, String deviceId) async {
    if (isClosed) return;
    emit(QRLoginLoading());

    final result = await repository.unbindDevice(studentId, deviceId);

    if (isClosed) return;
    result.fold(
      (failure) => emit(QRLoginError(failure.message)),
      (_) => loadStudentDevices(studentId),
    );
  }

  void reset() {
    if (!isClosed) {
      emit(QRLoginInitial());
    }
  }
}
