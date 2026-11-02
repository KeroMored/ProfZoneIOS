import 'package:flutter/material.dart';

class AppConstants {
  // App Info
  static const String appName = 'ProfZone';
  static const String appVersion = '1.0.0';

  // App Colors - Brand Colors from Logo
  static const Color primaryColor = Color(0xFF153d6e); // Deep Blue (أزرق غامق)
  static const Color primaryLightColor = Color(0xFF2a5a8f); // Light Blue
  static const Color primaryDarkColor = Color(0xFF0d2847); // Dark Blue
  static const Color secondaryColor = Color(0xFFec8345); // Orange (برتقالي)
  static const Color accentColor = Color(0xFF2f828d); // Teal (أخضر مزرق)

  // Pagination
  static const int pageSize = 20;
  static const int maxCacheAge = 3600; // 1 hour in seconds

  // Image
  static const int imageQuality = 85;
  static const int maxImageWidth = 1920;
  static const int maxImageHeight = 1080;

  // Cache Duration
  static const Duration cacheDuration = Duration(days: 7);

  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Offline Sync
  static const int maxRetryAttempts = 3;
  static const Duration retryDelay = Duration(seconds: 5);
}
