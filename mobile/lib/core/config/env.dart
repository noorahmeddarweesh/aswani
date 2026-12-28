import 'package:flutter/foundation.dart';

/// Build-time configuration, passed with --dart-define:
///
/// ```sh
/// flutter run --dart-define=USE_MOCKS=true
/// flutter run --dart-define=USE_MOCKS=false \
///   --dart-define=BASE_URL=https://your-app.up.railway.app/api \
///   --dart-define=FALLBACK_BASE_URL=https://criteria-kindness-unfasten.ngrok-free.dev/api
/// ```
///
/// Only the dependency-injection providers read [useMocks]; nothing else in
/// the app may branch on it.
abstract final class Env {
  static const bool useMocks = bool.fromEnvironment('USE_MOCKS');

  static const String _definedBaseUrl = String.fromEnvironment('BASE_URL');

  /// Optional secondary API base URL (e.g. local ngrok tunnel when Railway
  /// is primary, or vice-versa) used automatically when [baseUrl] is
  /// unreachable.
  static const String fallbackBaseUrl = String.fromEnvironment(
    'FALLBACK_BASE_URL',
  );

  /// When running on Web (Chrome), localhost:8000 is directly reachable.
  /// On Android emulator, 10.0.2.2 maps to the host machine's localhost.
  static String get baseUrl {
    if (_definedBaseUrl.isNotEmpty) return _definedBaseUrl;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000/api'
        : 'http://localhost:8000/api';
  }

  static const String mapboxToken = String.fromEnvironment('MAPBOX_TOKEN');

  /// Shown in Settings > About. Keep in step with `version:` in pubspec.yaml
  /// (test/core/config/env_test.dart checks it).
  static const String appVersion = '0.1.0';
}
