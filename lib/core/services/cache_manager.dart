import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized cache management service
/// Handles cache expiration, invalidation, and storage
class CacheManager {
  final SharedPreferences prefs;

  CacheManager({required this.prefs});

  // Cache durations
  static const Duration staticDataDuration = Duration(hours: 24);
  static const Duration statsDataDuration = Duration(hours: 1);
  static const Duration dynamicDataDuration = Duration(minutes: 15);

  // ==================== CACHE KEYS ====================

  String _cacheKey(String key) => 'cache_$key';
  String _timestampKey(String key) => 'cache_timestamp_$key';

  // ==================== CACHE OPERATIONS ====================

  /// Save data to cache with timestamp
  Future<bool> save({
    required String key,
    required String data,
  }) async {
    try {
      await prefs.setString(_cacheKey(key), data);
      await prefs.setInt(_timestampKey(key), DateTime.now().millisecondsSinceEpoch);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get cached data if not expired
  Future<String?> get({
    required String key,
    Duration? maxAge,
  }) async {
    try {
      final timestamp = prefs.getInt(_timestampKey(key));
      if (timestamp == null) return null;

      final cacheDate = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final age = DateTime.now().difference(cacheDate);

      // Check if expired
      final maxAllowedAge = maxAge ?? staticDataDuration;
      if (age > maxAllowedAge) {
        await invalidate(key);
        return null;
      }

      return prefs.getString(_cacheKey(key));
    } catch (e) {
      return null;
    }
  }

  /// Invalidate specific cache
  Future<bool> invalidate(String key) async {
    try {
      await prefs.remove(_cacheKey(key));
      await prefs.remove(_timestampKey(key));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Invalidate all caches with a specific prefix
  Future<void> invalidatePrefix(String prefix) async {
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('cache_$prefix')) {
        await prefs.remove(key);
      }
    }
  }

  /// Clear all cached data
  Future<void> clearAll() async {
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('cache_')) {
        await prefs.remove(key);
      }
    }
  }

  /// Get cache age in duration
  Future<Duration?> getCacheAge(String key) async {
    final timestamp = prefs.getInt(_timestampKey(key));
    if (timestamp == null) return null;

    final cacheDate = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateTime.now().difference(cacheDate);
  }

  /// Check if cache exists and is fresh
  Future<bool> isFresh({
    required String key,
    Duration? maxAge,
  }) async {
    final age = await getCacheAge(key);
    if (age == null) return false;

    final maxAllowedAge = maxAge ?? staticDataDuration;
    return age <= maxAllowedAge;
  }

  // ==================== TYPED CACHE HELPERS ====================

  /// Save JSON data
  Future<bool> saveJson({
    required String key,
    required Map<String, dynamic> data,
  }) async {
    try {
      final jsonString = jsonEncode(data);
      return await save(key: key, data: jsonString);
    } catch (e) {
      return false;
    }
  }

  /// Get JSON data
  Future<Map<String, dynamic>?> getJson({
    required String key,
    Duration? maxAge,
  }) async {
    try {
      final cached = await get(key: key, maxAge: maxAge);
      if (cached == null) return null;

      return jsonDecode(cached) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save list of JSON objects
  Future<bool> saveJsonList({
    required String key,
    required List<Map<String, dynamic>> data,
  }) async {
    try {
      final jsonString = jsonEncode(data);
      return await save(key: key, data: jsonString);
    } catch (e) {
      return false;
    }
  }

  /// Get list of JSON objects
  Future<List<Map<String, dynamic>>?> getJsonList({
    required String key,
    Duration? maxAge,
  }) async {
    try {
      final cached = await get(key: key, maxAge: maxAge);
      if (cached == null) return null;

      final decoded = jsonDecode(cached) as List<dynamic>;
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      return null;
    }
  }

  // ==================== DOMAIN-SPECIFIC CACHE KEYS ====================

  // Students
  String studentsListKey(String teacherId) => 'students_$teacherId';
  String studentDetailKey(String studentId) => 'student_detail_$studentId';

  // Groups
  String groupsListKey(String teacherId) => 'groups_$teacherId';
  String groupDetailKey(String groupId) => 'group_detail_$groupId';

  // Payment Types
  String paymentTypesKey(String teacherId) => 'payment_types_$teacherId';

  // Stats
  String teacherStatsKey(String teacherId) => 'teacher_stats_$teacherId';
  String studentStatsKey(String teacherId, String studentId) => 'student_stats_${teacherId}_$studentId';
  String groupStatsKey(String groupId) => 'group_stats_$groupId';

  // Dashboard
  String dashboardKey(String teacherId) => 'dashboard_$teacherId';

  // ==================== CACHE STRATEGIES ====================

  /// Cache strategy for static data (rarely changes)
  Future<T?> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    required Future<bool> Function(T data) saver,
    Duration? maxAge,
  }) async {
    // Try to get from cache first
    final cached = await get(key: key, maxAge: maxAge ?? staticDataDuration);
    if (cached != null) {
      try {
        // Deserialize and return
        return jsonDecode(cached) as T;
      } catch (e) {
        // If deserialization fails, fetch fresh data
        await invalidate(key);
      }
    }

    // Fetch fresh data
    final fresh = await fetcher();

    // Save to cache
    await saver(fresh);

    return fresh;
  }

  /// Cache strategy for lists with pagination
  Future<List<Map<String, dynamic>>?> getCachedList({
    required String key,
    Duration? maxAge,
  }) async {
    return await getJsonList(key: key, maxAge: maxAge);
  }

  Future<bool> saveCachedList({
    required String key,
    required List<Map<String, dynamic>> data,
  }) async {
    return await saveJsonList(key: key, data: data);
  }

  // ==================== CACHE WARMING ====================

  /// Pre-load commonly used data
  Future<void> warmCache({
    required String teacherId,
    required Future<void> Function() loader,
  }) async {
    try {
      await loader();
    } catch (e) {
      // Fail silently - cache warming is not critical
    }
  }

  // ==================== CACHE STATS ====================

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    final keys = prefs.getKeys();
    final cacheKeys = keys.where((k) => k.startsWith('cache_')).toList();

    int totalCached = 0;
    int expired = 0;
    int fresh = 0;

    for (final key in cacheKeys) {
      if (key.contains('timestamp')) continue;

      totalCached++;

      final dataKey = key.replaceFirst('cache_', '');
      final isCacheFresh = await isFresh(key: dataKey);

      if (isCacheFresh) {
        fresh++;
      } else {
        expired++;
      }
    }

    return {
      'totalCached': totalCached,
      'fresh': fresh,
      'expired': expired,
      'hitRate': totalCached > 0 ? (fresh / totalCached) * 100 : 0.0,
    };
  }
}
