import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import '../core/flavor_config.dart';

/// Loads a [FlavorConfig] from a JSON asset bundled with the app.
///
/// Declare the folder under `assets:` in your `pubspec.yaml` first:
///
/// ```yaml
/// flutter:
///   assets:
///     - config/
/// ```
///
/// then load the file for the flavor you are building:
///
/// ```dart
/// final config = await JsonLoader.load('config/dev.json');
/// FlavorConfig.initialize(config);
/// ```
///
/// Remember that asset contents ship inside the app bundle and can be read out
/// of any released binary, so they must not contain secrets.
class JsonLoader {
  const JsonLoader._();

  /// Reads [asset], decodes it and validates it into a [FlavorConfig].
  ///
  /// Pass [bundle] to read from somewhere other than [rootBundle], which is
  /// useful in tests.
  ///
  /// Throws a [StateError] if the asset cannot be read (most often because it
  /// is missing from `pubspec.yaml`), a [FormatException] if it is not valid
  /// JSON, and an [ArgumentError] if a value has the wrong type. Each message
  /// names [asset] so the failure points at a file.
  static Future<FlavorConfig> load(String asset, {AssetBundle? bundle}) async {
    final String text;
    try {
      text = await (bundle ?? rootBundle).loadString(asset);
    } on FlutterError catch (error) {
      throw StateError(
        'Could not load flavor configuration asset "$asset". Check that the '
        'file exists and that its folder is listed under "assets:" in '
        'pubspec.yaml. ($error)',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (error) {
      throw FormatException(
        'Flavor configuration asset "$asset" is not valid JSON: '
        '${error.message}',
        error.source,
        error.offset,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ArgumentError.value(
        asset,
        'asset',
        'must contain a JSON object at the top level, found '
            '${decoded.runtimeType}',
      );
    }

    try {
      return FlavorConfig.fromMap(decoded);
    } on ArgumentError catch (error) {
      throw ArgumentError(
        'Invalid flavor configuration in asset "$asset": ${error.message} '
        '(${error.name ?? 'value'}: ${error.invalidValue})',
      );
    }
  }
}
