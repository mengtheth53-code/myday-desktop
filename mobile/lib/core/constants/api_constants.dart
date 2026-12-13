import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

/// Global API constants and host-resolution logic for the MyDay mobile client.
class ApiConstants {
  /// Base API path
  static const String apiVersion = '/api/v1';

  /// Default port
  static const int defaultPort = 8080;

  /// Dynamically resolves the backend host address based on the running platform:
  /// - Android Emulator: 10.0.2.2 (special alias to host loopback 127.0.0.1)
  /// - iOS Simulator, Web, Windows Desktop, macOS: localhost
  static String get defaultBaseUrl {
    if (kIsWeb) {
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
      return 'http://$host:$defaultPort$apiVersion';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:$defaultPort$apiVersion';
      }
      if (Platform.isIOS) {
        // Physical iPhone connected via hotspot/USB or local Wi-Fi
        return 'http://172.20.10.3:$defaultPort$apiVersion';
      }
    } catch (_) {
      // Fallback for non-standard environments
    }
    return 'http://localhost:$defaultPort$apiVersion';
  }

  /// Mutable runtime base URL (allows users/testers to point to a custom server IP)
  static String baseUrl = defaultBaseUrl;

  // Endpoint paths
  static const String authLogin = '/auth/login';
  static const String authRegister = '/auth/register';
  static const String authMe = '/auth/me';

  static const String tasks = '/tasks';
  static const String tasksPaged = '/tasks/paged';
  static const String dashboardSummary = '/dashboard/summary';

  static const String categories = '/categories';
  static const String goals = '/goals';
  static const String habits = '/habits';
}
