import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../utils/logger.dart';

abstract class NetworkInfo {
  Future<bool> get isConnected;
  Stream<InternetStatus> get onStatusChange;
}

class NetworkInfoImpl implements NetworkInfo {
  final InternetConnection connectionChecker;

  NetworkInfoImpl(this.connectionChecker);

  @override
  Future<bool> get isConnected async {
    try {
      AppLogger.debug('Checking internet connection...');
      
      // Use a timeout to avoid long waits
      final result = await connectionChecker.hasInternetAccess
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              AppLogger.warning('Connection check timed out - assuming connected');
              // Timeout means network is slow but might be available
              // Return true and let Firebase handle actual connectivity
              return true;
            },
          );
      
      AppLogger.debug('Connection check result: $result');
      return result;
    } catch (e) {
      AppLogger.warning('Error checking connection - assuming connected: $e');
      // On error, assume connected and let Firebase handle it
      // This prevents false negatives
      return true;
    }
  }

  @override
  Stream<InternetStatus> get onStatusChange =>
      connectionChecker.onStatusChange;
}
