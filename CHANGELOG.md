## 1.0.2

- Switched `FlavorBanner` from `package:flutter/material.dart` to
  `package:flutter/widgets.dart` to avoid `material.dart` deprecation warnings
  on newer Flutter SDKs while keeping compatibility with Flutter `>=3.24.0`.
- Added library-level documentation in `lib/typed_flavor_config.dart`.

## 1.0.1

- Updated `repository` and `issue_tracker` URLs in `pubspec.yaml` to match the
  GitHub repository.

## 1.0.0

Initial release.

### Features

- `FlavorConfig` with validated app, API, feature-flag and variable settings,
  published app-wide via `FlavorConfig.initialize` / `FlavorConfig.instance`.
- `Flavor` with `dev`, `staging`, `uat` and `prod` constants plus
  `Flavor.parse` for custom flavors.
- `JsonLoader` for bundled `config/*.json` assets and `DartDefineLoader` for
  compile-time `--dart-define` values.
- `FlavorBanner`, which labels every non-production build and renders nothing
  in production.
- `dart run typed_flavor_config init` to generate starter configuration files.

### Production safety

- A flavor marked production must use an `https://` base URL and must have
  logging disabled; either violation throws at construction.
- Whether a flavor is production is an explicit property rather than a match on
  the name `prod`, so flavors such as `production`, `release` and `live` are
  covered too. Set it yourself with `Flavor.parse(name, isProduction: …)` or
  `"isProduction"` in JSON.

### Validation

- Every value parsed from a map, asset or define is type-checked, and a bad
  entry throws an `ArgumentError` naming the key. In particular a non-boolean
  feature flag (`"payment": "true"`) and a non-numeric `timeoutSeconds` are
  errors rather than a silently disabled feature or a silently restored
  default.
- `JsonLoader` names the failing asset in its error for a missing file,
  malformed JSON, a non-object top level and an invalid value.
