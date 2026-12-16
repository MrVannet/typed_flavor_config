import 'package:flutter/widgets.dart';

import '../core/flavor_config.dart';

/// Overlays a corner banner naming the current flavor, except in production.
///
/// Wrap the widget you want labelled — typically the `home` of your
/// `MaterialApp`, so the banner sits inside the app's [Directionality]:
///
/// ```dart
/// MaterialApp(
///   home: FlavorBanner(child: HomePage()),
/// )
/// ```
///
/// Nothing is rendered when [FlavorConfig.isProduction] is `true`, so this is
/// safe to leave in release builds.
class FlavorBanner extends StatelessWidget {
  /// The widget to wrap.
  final Widget child;

  /// The banner's background colour.
  final Color color;

  /// Where the banner is drawn.
  final BannerLocation location;

  /// The configuration to read.
  ///
  /// Defaults to [FlavorConfig.instance]. Pass one explicitly in tests, or to
  /// label a subtree with a configuration other than the published one.
  final FlavorConfig? config;

  /// Creates a flavor banner.
  const FlavorBanner({
    super.key,
    required this.child,
    this.color = const Color(0xFFFF5722),
    this.location = BannerLocation.topEnd,
    this.config,
  });

  @override
  Widget build(BuildContext context) {
    final current =
        config ?? (FlavorConfig.isInitialized ? FlavorConfig.instance : null);
    if (current == null || current.isProduction) return child;
    return Banner(
      message: current.flavor.name.toUpperCase(),
      location: location,
      color: color,
      child: child,
    );
  }
}
