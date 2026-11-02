import 'package:equatable/equatable.dart';

import '../../data/models/settings_model.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsInitial extends SettingsState {}

class SettingsLoading extends SettingsState {}

class SettingsLoaded extends SettingsState {
  final SettingsModel settings;

  const SettingsLoaded(this.settings);

  @override
  List<Object?> get props => [settings];
}

class SettingsError extends SettingsState {
  final String message;

  const SettingsError(this.message);

  @override
  List<Object?> get props => [message];
}

class SettingsUpdating extends SettingsState {
  final String message;

  const SettingsUpdating(this.message);

  @override
  List<Object?> get props => [message];
}

class SettingsUpdated extends SettingsState {
  final SettingsModel settings;

  const SettingsUpdated(this.settings);

  @override
  List<Object?> get props => [settings];
}

class DevicesLoaded extends SettingsState {
  final List<DeviceInfo> devices;

  const DevicesLoaded(this.devices);

  @override
  List<Object?> get props => [devices];
}

class DeviceRemoved extends SettingsState {}

class QRCodeRegenerated extends SettingsState {}

class AccountDeleting extends SettingsState {}

class AccountDeleted extends SettingsState {}

class LoggedOut extends SettingsState {}
