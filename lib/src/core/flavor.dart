/// A named build flavor (environment), such as `dev`, `staging` or `prod`.
///
/// Use one of the predefined constants ([dev], [staging], [uat], [prod]) or
/// create a custom flavor with [Flavor.parse]:
///
/// ```dart
/// final qa = Flavor.parse('qa');
/// final euProd = Flavor.parse('production_eu', isProduction: true);
/// ```
///
/// Whether a flavor counts as production is an explicit property
/// ([isProduction]) rather than a guess made from its name, because the
/// production safety rules in [FlavorConfig] depend on it.
final class Flavor {
  /// This flavor's identifier, for example `dev`.
  ///
  /// Always matches `^[a-z][a-z0-9_-]*$`, so it is safe to interpolate into
  /// asset paths such as `config/$name.json`.
  final String name;

  /// Whether this flavor represents a production release.
  ///
  /// When `true`, [FlavorConfig] requires an HTTPS base URL and disabled
  /// logging, and [FlavorBanner] renders nothing.
  final bool isProduction;

  const Flavor._(this.name, {this.isProduction = false});

  /// The `dev` flavor: local development.
  static const dev = Flavor._('dev');

  /// The `staging` flavor: a production-like environment for integration.
  static const staging = Flavor._('staging');

  /// The `uat` flavor: user acceptance testing.
  static const uat = Flavor._('uat');

  /// The `prod` flavor: the real production release.
  static const prod = Flavor._('prod', isProduction: true);

  /// Flavor names that [Flavor.parse] treats as production by default.
  ///
  /// Pass `isProduction` explicitly to override this for any other name.
  static const productionNames = <String>{
    'prod',
    'production',
    'release',
    'live',
  };

  static final RegExp _namePattern = RegExp(r'^[a-z][a-z0-9_-]*$');

  /// Parses [name] into a [Flavor].
  ///
  /// Throws an [ArgumentError] unless [name] starts with a lowercase letter and
  /// contains only lowercase letters, digits, underscores or hyphens. This
  /// keeps the name safe to use in file paths.
  ///
  /// If [isProduction] is omitted it defaults to whether [name] is one of
  /// [productionNames]. Supply it explicitly for a production flavor named
  /// something else (`Flavor.parse('live_eu', isProduction: true)`), or to keep
  /// a production-sounding name out of production mode.
  factory Flavor.parse(String name, {bool? isProduction}) {
    if (!_namePattern.hasMatch(name)) {
      throw ArgumentError.value(
        name,
        'name',
        'must start with a lowercase letter and contain only lowercase '
            'letters, digits, underscores or hyphens',
      );
    }
    return Flavor._(
      name,
      isProduction: isProduction ?? productionNames.contains(name),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Flavor &&
          name == other.name &&
          isProduction == other.isProduction;

  @override
  int get hashCode => Object.hash(name, isProduction);

  @override
  String toString() => name;
}
