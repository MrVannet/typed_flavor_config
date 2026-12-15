import '../core/flavor_config.dart';

/// Builds a [FlavorConfig] from compile-time `--dart-define` values.
///
/// ```bash
/// flutter run \
///   --dart-define=FLAVOR=dev \
///   --dart-define=APP_NAME="My App dev" \
///   --dart-define=BASE_URL=https://dev.example.com \
///   --dart-define=ENABLE_LOGGING=true
/// ```
///
/// Recognised defines:
///
/// | Define            | Type   | Required | Default |
/// |-------------------|--------|----------|---------|
/// | `FLAVOR`          | String | yes      | —       |
/// | `APP_NAME`        | String | yes      | —       |
/// | `BASE_URL`        | String | yes      | —       |
/// | `APPLICATION_ID`  | String | no       | unset   |
/// | `IS_PRODUCTION`   | bool   | no       | by name |
/// | `ENABLE_LOGGING`  | bool   | no       | `false` |
/// | `TIMEOUT_SECONDS` | int    | no       | `30`    |
///
/// Defines are read with `const String.fromEnvironment`, which is the only
/// form that works in release builds, so the set of keys is fixed at compile
/// time and cannot be extended at runtime. Use `JsonLoader` if you need
/// feature flags or custom variables.
///
/// Values passed this way are compiled into the binary and can be recovered
/// from a released app, so they must not contain secrets.
class DartDefineLoader {
  const DartDefineLoader._();

  /// Reads the `--dart-define` values and validates them into a
  /// [FlavorConfig].
  ///
  /// Throws a [StateError] if a required define is missing, and an
  /// [ArgumentError] if a value is invalid.
  static FlavorConfig load() {
    const flavor = String.fromEnvironment('FLAVOR');
    const appName = String.fromEnvironment('APP_NAME');
    const applicationId = String.fromEnvironment('APPLICATION_ID');
    const baseUrl = String.fromEnvironment('BASE_URL');
    const enableLogging = bool.fromEnvironment('ENABLE_LOGGING');
    const hasIsProduction = bool.hasEnvironment('IS_PRODUCTION');
    const isProduction = bool.fromEnvironment('IS_PRODUCTION');
    const timeoutSeconds = int.fromEnvironment(
      'TIMEOUT_SECONDS',
      defaultValue: 30,
    );

    if (flavor.isEmpty) {
      throw StateError(
        'Missing required define: --dart-define=FLAVOR=...',
      );
    }
    if (appName.isEmpty) {
      throw StateError(
        'Missing required define: --dart-define=APP_NAME=...',
      );
    }
    if (baseUrl.isEmpty) {
      throw StateError(
        'Missing required define: --dart-define=BASE_URL=...',
      );
    }

    return FlavorConfig.fromMap({
      'flavor': flavor,
      'appName': appName,
      if (applicationId.isNotEmpty) 'applicationId': applicationId,
      if (hasIsProduction) 'isProduction': isProduction,
      'baseUrl': baseUrl,
      'enableLogging': enableLogging,
      'timeoutSeconds': timeoutSeconds,
    });
  }
}
