import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

/// Local data source for caching user authentication data
abstract class AuthLocalDataSource {
  /// Save user data to local storage
  Future<void> cacheUser(UserModel user);

  /// Get cached user data from local storage
  Future<UserModel?> getCachedUser();

  /// Clear cached user data
  Future<void> clearCache();

  /// Check if user data is cached
  Future<bool> hasCache();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const String _cachedUserKey = 'CACHED_USER';

  AuthLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> cacheUser(UserModel user) async {
    final userJson = json.encode(user.toJson());
    await sharedPreferences.setString(_cachedUserKey, userJson);
  }

  @override
  Future<UserModel?> getCachedUser() async {
    final userJsonString = sharedPreferences.getString(_cachedUserKey);
    
    if (userJsonString == null) {
      return null;
    }

    try {
      final userJson = json.decode(userJsonString) as Map<String, dynamic>;
      return UserModel.fromJson(userJson);
    } catch (e) {
      // If there's an error parsing, clear the cache
      await clearCache();
      return null;
    }
  }

  @override
  Future<void> clearCache() async {
    await sharedPreferences.remove(_cachedUserKey);
  }

  @override
  Future<bool> hasCache() async {
    return sharedPreferences.containsKey(_cachedUserKey);
  }
}
