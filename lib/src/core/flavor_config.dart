import 'package:meta/meta.dart';

import '../models/api_config.dart';
import '../models/app_config.dart';
import 'flavor.dart';

/// The resolved configuration for one build flavor.
///
/// Build one directly, or parse one with [FlavorConfig.fromMap], `JsonLoader`
/// or `DartDefineLoader`, then publish it with [initialize] so the rest of the
/// app can read it through [instance]:
///
/// ```dart
/// FlavorConfig.initialize(await JsonLoader.load('config/dev.json'));
/// // later, anywhere
/// if (FlavorConfig.instance.isFeatureEnabled('payment')) { ... }
/// ```
///
/// ## Configuration values are not secrets
///
/// Whether they come from a bundled JSON asset or from `--dart-define`, these
/// values are embedded in the shipped binary and can be extracted from any
/// APK or IPA. Never put API keys, tokens or passwords in a flavor config;
/// fetch those at runtime from a server or a platform keystore instead.
final class FlavorConfig {
  /// The flavor this configuration belongs to.
  final Flavor flavor;

  /// Application-level settings (name, application id, logging).
  final AppConfig app;

  /// Network settings (base URL, timeout).
  final ApiConfig api;

  /// Boolean feature switches, keyed by feature name. Unmodifiable.
  final Map<String, bool> features;

  /// Free-form string values, keyed by name. Unmodifiable.
  final Map<String, String> variables;

  static FlavorConfig? _instance;

  /// Creates a configuration and validates it.
  ///
  /// Throws an [ArgumentError] if [AppConfig.name] is blank, or if
  /// [Flavor.isProduction] is `true` while the base URL is not HTTPS or
  /// logging is enabled.
  FlavorConfig({
    required this.flavor,
    required this.app,
    required this.api,
    Map<String, bool> features = const {},
    Map<String, String> variables = const {},
  })  : features = Map.unmodifiable(features),
        variables = Map.unmodifiable(variables) {
    if (app.name.trim().isEmpty) {
      throw ArgumentError.value(app.name, 'app.name', 'must not be blank');
    }
    if (flavor.isProduction) {
      if (api.baseUrl.scheme != 'https') {
        throw ArgumentError.value(
          api.baseUrl.toString(),
          'api.baseUrl',
          'production flavor "${flavor.name}" requires an https:// base URL',
        );
      }
      if (app.enableLogging) {
        throw ArgumentError.value(
          true,
          'app.enableLogging',
          'must be false for production flavor "${flavor.name}"',
        );
      }
    }
  }

  /// Publishes [config] as the app-wide [instance].
  ///
  /// Throws a [StateError] if a configuration is already published, unless
  /// [allowOverride] is `true`.
  static void initialize(FlavorConfig config, {bool allowOverride = false}) {
    if (_instance != null && !allowOverride) {
      throw StateError(
        'FlavorConfig is already initialized with flavor '
        '"${_instance!.flavor.name}". Pass allowOverride: true to replace it.',
      );
    }
    _instance = config;
  }

  /// Clears the published [instance]. Intended for tests.
  @visibleForTesting
  static void reset() {
    _instance = null;
  }

  /// Whether a configuration has been published with [initialize].
  static bool get isInitialized => _instance != null;

  /// The published configuration.
  ///
  /// Throws a [StateError] if [initialize] has not been called.
  static FlavorConfig get instance =>
      _instance ??
      (throw StateError(
        'FlavorConfig is not initialized. Call FlavorConfig.initialize(...) '
        'before reading FlavorConfig.instance.',
      ));

  /// Whether [flavor] is a production flavor.
  bool get isProduction => flavor.isProduction;

  /// Shorthand for `app.name`.
  String get appName => app.name;

  /// Shorthand for `app.applicationId`.
  String? get applicationId => app.applicationId;

  /// The API base URL as a string, without a trailing slash.
  String get baseUrl => api.baseUrl.toString();

  /// Shorthand for `app.enableLogging`.
  bool get enableLogging => app.enableLogging;

  /// Whether the feature [key] is enabled; `false` if it is not configured.
  bool isFeatureEnabled(String key) => features[key] ?? false;

  /// The variable [key], or `null` if it is not configured.
  String? variable(String key) => variables[key];

  /// Builds a configuration from a decoded JSON object.
  ///
  /// Recognised keys:
  ///
  /// | Key              | Type            | Required |
  /// |------------------|-----------------|----------|
  /// | `flavor`         | `String`        | yes      |
  /// | `appName`        | `String`        | yes      |
  /// | `baseUrl`        | `String`        | yes      |
  /// | `applicationId`  | `String`        | no       |
  /// | `isProduction`   | `bool`          | no       |
  /// | `enableLogging`  | `bool`          | no       |
  /// | `timeoutSeconds` | `num`           | no       |
  /// | `features`       | `Map<…, bool>`  | no       |
  /// | `variables`      | `Map<…, scalar>`| no       |
  ///
  /// Every value is type-checked: a wrongly typed entry throws an
  /// [ArgumentError] naming the offending key rather than being silently
  /// dropped or replaced with a default. In particular a quoted boolean such
  /// as `{"features": {"payment": "true"}}` is an error, not a disabled
  /// feature.
  factory FlavorConfig.fromMap(Map<String, dynamic> map) {
    final flavorName = _requireString(map, 'flavor');
    final appName = _requireString(map, 'appName');
    final rawBaseUrl = _requireString(map, 'baseUrl');

    return FlavorConfig(
      flavor: Flavor.parse(
        flavorName,
        isProduction: _optionalBool(map, 'isProduction'),
      ),
      app: AppConfig(
        name: appName.trim(),
        applicationId: _optionalString(map, 'applicationId'),
        enableLogging: _optionalBool(map, 'enableLogging') ?? false,
      ),
      api: ApiConfig(
        baseUrl: rawBaseUrl,
        timeout: Duration(seconds: _optionalInt(map, 'timeoutSeconds') ?? 30),
      ),
      features: _parseFeatures(map['features']),
      variables: _parseVariables(map['variables']),
    );
  }

  static String _requireString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) {
      throw ArgumentError.notNull(key);
    }
    if (value is! String) {
      throw ArgumentError.value(
        value,
        key,
        'must be a string, found ${value.runtimeType}',
      );
    }
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, key, 'must not be blank');
    }
    return value;
  }

  static String? _optionalString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! String) {
      throw ArgumentError.value(
        value,
        key,
        'must be a string, found ${value.runtimeType}',
      );
    }
    return value;
  }

  static bool? _optionalBool(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! bool) {
      throw ArgumentError.value(
        value,
        key,
        'must be a boolean (true or false), found ${value.runtimeType}',
      );
    }
    return value;
  }

  static int? _optionalInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! num) {
      throw ArgumentError.value(
        value,
        key,
        'must be a number, found ${value.runtimeType}',
      );
    }
    return value.toInt();
  }

  static Map<String, bool> _parseFeatures(Object? raw) {
    if (raw == null) return const {};
    if (raw is! Map) {
      throw ArgumentError.value(
        raw,
        'features',
        'must be an object of boolean values, found ${raw.runtimeType}',
      );
    }
    final result = <String, bool>{};
    raw.forEach((key, value) {
      if (value is! bool) {
        throw ArgumentError.value(
          value,
          'features["$key"]',
          'must be a boolean (true or false), found ${value.runtimeType}',
        );
      }
      result['$key'] = value;
    });
    return result;
  }

  static Map<String, String> _parseVariables(Object? raw) {
    if (raw == null) return const {};
    if (raw is! Map) {
      throw ArgumentError.value(
        raw,
        'variables',
        'must be an object of string values, found ${raw.runtimeType}',
      );
    }
    final result = <String, String>{};
    raw.forEach((key, value) {
      if (value == null || value is Map || value is Iterable) {
        throw ArgumentError.value(
          value,
          'variables["$key"]',
          'must be a string, number or boolean',
        );
      }
      result['$key'] = '$value';
    });
    return result;
  }

  @override
  String toString() => 'FlavorConfig(${flavor.name}, ${app.name}, $baseUrl)';
}
