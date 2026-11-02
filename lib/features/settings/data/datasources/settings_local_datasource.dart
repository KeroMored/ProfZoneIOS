import 'package:shared_preferences/shared_preferences.dart';

abstract class SettingsLocalDataSource {
  Future<String> getTheme();
  Future<void> saveTheme(String theme);
  Future<String> getLanguage();
  Future<void> saveLanguage(String language);
  Future<bool> getBiometricEnabled();
  Future<void> saveBiometricEnabled(bool enabled);
  Future<void> clearAll();
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const String _themeKey = 'app_theme';
  static const String _languageKey = 'app_language';
  static const String _biometricKey = 'biometric_enabled';

  SettingsLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<String> getTheme() async {
    return sharedPreferences.getString(_themeKey) ?? 'system';
  }

  @override
  Future<void> saveTheme(String theme) async {
    await sharedPreferences.setString(_themeKey, theme);
  }

  @override
  Future<String> getLanguage() async {
    return sharedPreferences.getString(_languageKey) ?? 'english';
  }

  @override
  Future<void> saveLanguage(String language) async {
    await sharedPreferences.setString(_languageKey, language);
  }

  @override
  Future<bool> getBiometricEnabled() async {
    return sharedPreferences.getBool(_biometricKey) ?? false;
  }

  @override
  Future<void> saveBiometricEnabled(bool enabled) async {
    await sharedPreferences.setBool(_biometricKey, enabled);
  }

  @override
  Future<void> clearAll() async {
    await sharedPreferences.remove(_themeKey);
    await sharedPreferences.remove(_languageKey);
    await sharedPreferences.remove(_biometricKey);
  }
}
