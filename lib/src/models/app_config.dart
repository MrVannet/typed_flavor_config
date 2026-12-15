/// Application-level settings for one flavor.
final class AppConfig {
  /// The display name of the app for this flavor, e.g. `My App dev`.
  ///
  /// Must not be blank; [FlavorConfig] rejects a blank name.
  final String name;

  /// The platform application id (Android `applicationId`, iOS bundle id).
  ///
  /// This is informational on the Dart side: it does not change how the app is
  /// built. Keep it in step with the `productFlavors` in your Gradle config
  /// and the bundle id in your Xcode config so logs and diagnostics agree with
  /// the installed package.
  final String? applicationId;

  /// Whether verbose logging should be enabled.
  ///
  /// [FlavorConfig] requires this to be `false` for a production flavor.
  final bool enableLogging;

  /// Creates application settings.
  const AppConfig({
    required this.name,
    this.applicationId,
    this.enableLogging = false,
  });

  @override
  String toString() => 'AppConfig($name, applicationId: $applicationId, '
      'enableLogging: $enableLogging)';
}
