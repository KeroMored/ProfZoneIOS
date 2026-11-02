import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/settings_model.dart';
import '../../data/repositories/settings_repository_impl.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  final SettingsRepository repository;
  final FirebaseAuth firebaseAuth;

  SettingsModel? _currentSettings;

  SettingsCubit({
    required this.repository,
    required this.firebaseAuth,
  }) : super(SettingsInitial());

  Future<void> loadSettings(String userId) async {
    emit(SettingsLoading());

    final result = await repository.getSettings(userId);

    result.fold(
      (failure) => emit(SettingsError(failure.message)),
      (settings) {
        _currentSettings = settings;
        emit(SettingsLoaded(settings));
      },
    );
  }

  Future<void> updateTheme(AppTheme theme) async {
    if (_currentSettings == null) return;

    emit(const SettingsUpdating('Updating theme...'));

    final updated = _currentSettings!.copyWith(
      theme: theme,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> updateLanguage(AppLanguage language) async {
    if (_currentSettings == null) return;

    emit(const SettingsUpdating('Updating language...'));

    final updated = _currentSettings!.copyWith(
      language: language,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> updateNotifications({
    bool? enabled,
    NotificationFrequency? frequency,
    bool? email,
    bool? push,
    bool? attendance,
    bool? payment,
    bool? homework,
  }) async {
    if (_currentSettings == null) return;

    emit(const SettingsUpdating('Updating notifications...'));

    final updated = _currentSettings!.copyWith(
      notificationsEnabled: enabled ?? _currentSettings!.notificationsEnabled,
      notificationFrequency: frequency ?? _currentSettings!.notificationFrequency,
      emailNotifications: email ?? _currentSettings!.emailNotifications,
      pushNotifications: push ?? _currentSettings!.pushNotifications,
      attendanceReminders: attendance ?? _currentSettings!.attendanceReminders,
      paymentReminders: payment ?? _currentSettings!.paymentReminders,
      homeworkReminders: homework ?? _currentSettings!.homeworkReminders,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> updateSoundAndVibration({
    bool? sound,
    bool? vibration,
  }) async {
    if (_currentSettings == null) return;

    final updated = _currentSettings!.copyWith(
      soundEnabled: sound ?? _currentSettings!.soundEnabled,
      vibrationEnabled: vibration ?? _currentSettings!.vibrationEnabled,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> updateBiometric(bool enabled) async {
    if (_currentSettings == null) return;

    emit(const SettingsUpdating('Updating security...'));

    final updated = _currentSettings!.copyWith(
      biometricEnabled: enabled,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> updateProfileImage(String imageUrl) async {
    if (_currentSettings == null) return;

    emit(const SettingsUpdating('Updating profile...'));

    final updated = _currentSettings!.copyWith(
      profileImageUrl: imageUrl,
      lastUpdated: DateTime.now(),
    );

    final result = await repository.updateSettings(updated);

    result.fold(
      (failure) {
        emit(SettingsError(failure.message));
        if (_currentSettings != null) {
          emit(SettingsLoaded(_currentSettings!));
        }
      },
      (_) {
        _currentSettings = updated;
        emit(SettingsUpdated(updated));
      },
    );
  }

  Future<void> loadDevices(String userId) async {
    final result = await repository.getDevices(userId);

    result.fold(
      (failure) => emit(SettingsError(failure.message)),
      (devices) => emit(DevicesLoaded(devices)),
    );
  }

  Future<void> removeDevice(String userId, String deviceId) async {
    emit(const SettingsUpdating('Removing device...'));

    final result = await repository.removeDevice(userId, deviceId);

    result.fold(
      (failure) => emit(SettingsError(failure.message)),
      (_) {
        emit(DeviceRemoved());
        loadDevices(userId);
      },
    );
  }

  Future<void> regenerateQRCode(String userId) async {
    emit(const SettingsUpdating('Regenerating QR code...'));

    final result = await repository.regenerateQRCode(userId);

    result.fold(
      (failure) => emit(SettingsError(failure.message)),
      (_) => emit(QRCodeRegenerated()),
    );
  }

  Future<void> deleteAccount(String userId) async {
    emit(AccountDeleting());

    final result = await repository.deleteAccount(userId);

    result.fold(
      (failure) => emit(SettingsError(failure.message)),
      (_) => emit(AccountDeleted()),
    );
  }

  Future<void> logout() async {
    emit(const SettingsUpdating('Logging out...'));

    try {
      await firebaseAuth.signOut();
      await repository.logout();
      emit(LoggedOut());
    } catch (e) {
      emit(SettingsError(e.toString()));
    }
  }
}
