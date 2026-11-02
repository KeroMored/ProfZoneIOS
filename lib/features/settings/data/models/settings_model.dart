import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum AppTheme {
  light,
  dark,
  system,
}

enum AppLanguage {
  english,
  arabic,
}

enum NotificationFrequency {
  all,
  important,
  none,
}

class SettingsModel extends Equatable {
  final String userId;
  final AppTheme theme;
  final AppLanguage language;
  final bool notificationsEnabled;
  final NotificationFrequency notificationFrequency;
  final bool emailNotifications;
  final bool pushNotifications;
  final bool attendanceReminders;
  final bool paymentReminders;
  final bool homeworkReminders;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool biometricEnabled;
  final String? profileImageUrl;
  final List<String> trustedDevices;
  final DateTime lastUpdated;

  const SettingsModel({
    required this.userId,
    this.theme = AppTheme.system,
    this.language = AppLanguage.english,
    this.notificationsEnabled = true,
    this.notificationFrequency = NotificationFrequency.all,
    this.emailNotifications = true,
    this.pushNotifications = true,
    this.attendanceReminders = true,
    this.paymentReminders = true,
    this.homeworkReminders = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.biometricEnabled = false,
    this.profileImageUrl,
    this.trustedDevices = const [],
    required this.lastUpdated,
  });

  @override
  List<Object?> get props => [
        userId,
        theme,
        language,
        notificationsEnabled,
        notificationFrequency,
        emailNotifications,
        pushNotifications,
        attendanceReminders,
        paymentReminders,
        homeworkReminders,
        soundEnabled,
        vibrationEnabled,
        biometricEnabled,
        profileImageUrl,
        trustedDevices,
        lastUpdated,
      ];

  SettingsModel copyWith({
    String? userId,
    AppTheme? theme,
    AppLanguage? language,
    bool? notificationsEnabled,
    NotificationFrequency? notificationFrequency,
    bool? emailNotifications,
    bool? pushNotifications,
    bool? attendanceReminders,
    bool? paymentReminders,
    bool? homeworkReminders,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? biometricEnabled,
    String? profileImageUrl,
    List<String>? trustedDevices,
    DateTime? lastUpdated,
  }) {
    return SettingsModel(
      userId: userId ?? this.userId,
      theme: theme ?? this.theme,
      language: language ?? this.language,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationFrequency: notificationFrequency ?? this.notificationFrequency,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      attendanceReminders: attendanceReminders ?? this.attendanceReminders,
      paymentReminders: paymentReminders ?? this.paymentReminders,
      homeworkReminders: homeworkReminders ?? this.homeworkReminders,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      trustedDevices: trustedDevices ?? this.trustedDevices,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'theme': theme.name,
      'language': language.name,
      'notificationsEnabled': notificationsEnabled,
      'notificationFrequency': notificationFrequency.name,
      'emailNotifications': emailNotifications,
      'pushNotifications': pushNotifications,
      'attendanceReminders': attendanceReminders,
      'paymentReminders': paymentReminders,
      'homeworkReminders': homeworkReminders,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'biometricEnabled': biometricEnabled,
      'profileImageUrl': profileImageUrl,
      'trustedDevices': trustedDevices,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  factory SettingsModel.fromJson(Map<String, dynamic> json) {
    return SettingsModel(
      userId: json['userId'] as String,
      theme: AppTheme.values.firstWhere(
        (e) => e.name == json['theme'],
        orElse: () => AppTheme.system,
      ),
      language: AppLanguage.values.firstWhere(
        (e) => e.name == json['language'],
        orElse: () => AppLanguage.english,
      ),
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      notificationFrequency: NotificationFrequency.values.firstWhere(
        (e) => e.name == json['notificationFrequency'],
        orElse: () => NotificationFrequency.all,
      ),
      emailNotifications: json['emailNotifications'] as bool? ?? true,
      pushNotifications: json['pushNotifications'] as bool? ?? true,
      attendanceReminders: json['attendanceReminders'] as bool? ?? true,
      paymentReminders: json['paymentReminders'] as bool? ?? true,
      homeworkReminders: json['homeworkReminders'] as bool? ?? true,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      biometricEnabled: json['biometricEnabled'] as bool? ?? false,
      profileImageUrl: json['profileImageUrl'] as String?,
      trustedDevices: List<String>.from(json['trustedDevices'] ?? []),
      lastUpdated: (json['lastUpdated'] as Timestamp).toDate(),
    );
  }

  factory SettingsModel.initial(String userId) {
    return SettingsModel(
      userId: userId,
      lastUpdated: DateTime.now(),
    );
  }
}

class DeviceInfo extends Equatable {
  final String deviceId;
  final String deviceName;
  final String platform;
  final DateTime lastActive;
  final bool isCurrent;

  const DeviceInfo({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.lastActive,
    this.isCurrent = false,
  });

  @override
  List<Object?> get props => [deviceId, deviceName, platform, lastActive, isCurrent];

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'platform': platform,
      'lastActive': Timestamp.fromDate(lastActive),
      'isCurrent': isCurrent,
    };
  }

  factory DeviceInfo.fromJson(Map<String, dynamic> json) {
    return DeviceInfo(
      deviceId: json['deviceId'] as String,
      deviceName: json['deviceName'] as String,
      platform: json['platform'] as String,
      lastActive: (json['lastActive'] as Timestamp).toDate(),
      isCurrent: json['isCurrent'] as bool? ?? false,
    );
  }
}
