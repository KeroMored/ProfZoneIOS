import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

/// Service for handling Google Play in-app updates.
///
/// Flow (Flexible Update):
/// 1. On app start we ask Play Store if a newer version exists.
/// 2. If it does, the update is downloaded silently in the background
///    while the user keeps using the app normally.
/// 3. When the download finishes, Android installs the update the next
///    time the app is restarted — this is exactly the "update installed
///    itself" behavior.
///
/// Notes:
/// - Works only on Android builds distributed through Google Play
///   (debug builds / APK sideloads will silently fail and are ignored).
class AppUpdateService {
  AppUpdateService._();

  /// Checks for an available update and starts a silent flexible download.
  /// Never throws — failures are swallowed on purpose so the app never
  /// breaks because of an update check.
  static Future<void> checkAndDownloadUpdate() async {
    if (!Platform.isAndroid) return;

    try {
      final info = await InAppUpdate.checkForUpdate();

      final updateAvailable =
          info.updateAvailability == UpdateAvailability.updateAvailable ||
              info.installStatus == InstallStatus.downloaded;

      if (updateAvailable && info.flexibleUpdateAllowed) {
        // Downloads the update in the background; the user keeps using the app.
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          // Applies (installs) the downloaded update on next app restart.
          await _tryCompleteUpdate();
        }
      }
    } catch (e) {
      debugPrint('AppUpdateService: update check skipped/failed: $e');
    }
  }

  static Future<void> _tryCompleteUpdate() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (e) {
      // completeFlexibleUpdate can fail if the user declines the restart
      // prompt — the update simply installs on a later restart instead.
      debugPrint('AppUpdateService: completeFlexibleUpdate skipped: $e');
    }
  }
}
