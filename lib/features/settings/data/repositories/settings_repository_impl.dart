import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/settings_local_datasource.dart';
import '../datasources/settings_remote_datasource.dart';
import '../models/settings_model.dart';

abstract class SettingsRepository {
  Future<Either<Failure, SettingsModel>> getSettings(String userId);
  Future<Either<Failure, void>> updateSettings(SettingsModel settings);
  Future<Either<Failure, void>> deleteAccount(String userId);
  Future<Either<Failure, List<DeviceInfo>>> getDevices(String userId);
  Future<Either<Failure, void>> removeDevice(String userId, String deviceId);
  Future<Either<Failure, void>> regenerateQRCode(String userId);
  Future<Either<Failure, String>> getTheme();
  Future<Either<Failure, void>> saveTheme(String theme);
  Future<Either<Failure, String>> getLanguage();
  Future<Either<Failure, void>> saveLanguage(String language);
  Future<Either<Failure, void>> logout();
}

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsRemoteDataSource remoteDataSource;
  final SettingsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  SettingsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, SettingsModel>> getSettings(String userId) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      final settings = await remoteDataSource.getSettings(userId);
      return Right(settings);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSettings(SettingsModel settings) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.updateSettings(settings);
      await localDataSource.saveTheme(settings.theme.name);
      await localDataSource.saveLanguage(settings.language.name);
      await localDataSource.saveBiometricEnabled(settings.biometricEnabled);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount(String userId) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.deleteUserAccount(userId);
      await localDataSource.clearAll();
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DeviceInfo>>> getDevices(String userId) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      final devices = await remoteDataSource.getDevices(userId);
      return Right(devices);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeDevice(
    String userId,
    String deviceId,
  ) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.removeDevice(userId, deviceId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> regenerateQRCode(String userId) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.regenerateQRCode(userId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> getTheme() async {
    try {
      final theme = await localDataSource.getTheme();
      return Right(theme);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveTheme(String theme) async {
    try {
      await localDataSource.saveTheme(theme);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> getLanguage() async {
    try {
      final language = await localDataSource.getLanguage();
      return Right(language);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveLanguage(String language) async {
    try {
      await localDataSource.saveLanguage(language);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await localDataSource.clearAll();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
