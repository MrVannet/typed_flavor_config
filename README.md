# typed_flavor_config

Type-safe Flutter environment configuration, feature flags, application ID management, and flavor banners.

---

## Table of Contents

1. [Overview](#overview)
2. [Setup & Initialization](#setup--initialization)
3. [Loading a configuration](#loading-a-configuration)
4. [Reading the configuration](#reading-the-configuration)
5. [Showing a flavor banner](#showing-a-flavor-banner)
6. [How to Add a Flavor Key / Feature Flag](#how-to-add-a-flavor-key--feature-flag)
7. [Production safety rules](#production-safety-rules)
8. [How to Run](#how-to-run)
9. [How to Build](#how-to-build)
10. [Android setup](#android-setup)
11. [iOS setup](#ios-setup)
12. [Configuration values are not secrets](#configuration-values-are-not-secrets)

---

## Overview

`typed_flavor_config` manages multiple environments (`dev`, `staging`, `uat`, `prod`, or
custom flavors) across a Flutter application, from a single validated object.

### Key Features

- **JSON & Dart Define Loaders** — load configuration from a bundled asset
  (`config/*.json`) or from compile-time `--dart-define` flags.
- **Strict validation** — every value is type-checked. A wrongly typed entry
  throws an `ArgumentError` naming the offending key, rather than being silently
  dropped or replaced by a default.
- **Application ID handling** — record the platform package id per flavor.
- **Feature flags & custom variables** — boolean toggles and string key/values.
- **Flavor banner** — a corner banner on every non-production build.
- **Production safety checks** — a flavor marked production must use HTTPS and
  must have logging disabled.

---

## Setup & Initialization

### 1. Add the dependency

```yaml
dependencies:
  typed_flavor_config: ^1.0.0
```

### 2. Generate the configuration files

```bash
dart run typed_flavor_config init
```

This writes `config/dev.json`, `config/staging.json`, `config/uat.json` and
`config/prod.json`. Existing files are left alone, so the command is safe to
re-run.

### 3. Declare the folder as an asset

```yaml
flutter:
  assets:
    - config/
```

---

## Loading a configuration

### From a JSON asset (recommended)

`JsonLoader` reads one of the generated files and validates it. Publish the
result with `FlavorConfig.initialize` so the rest of the app can reach it:

```dart
// lib/app.dart
import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'package:flutter/material.dart';

Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = await JsonLoader.load('config/${flavor.name}.json');
  if (config.flavor != flavor) {
    throw StateError(
      'Flavor mismatch: expected ${flavor.name}, got ${config.flavor.name}',
    );
  }

  FlavorConfig.initialize(config);
  runApp(const MyApp());
}
```

Then give each flavor an entry point:

```dart
// lib/main_dev.dart
import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'app.dart';

Future<void> main() => bootstrap(Flavor.dev);
```

```dart
// lib/main.dart — production
import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'app.dart';

Future<void> main() => bootstrap(Flavor.prod);
```

> `bootstrap` is application code, not part of this package — copy it into your
> project. A complete, runnable version is in [`example/`](example).

### From `--dart-define`

`DartDefineLoader` reads compile-time defines instead of an asset. It is
synchronous and needs no asset declaration, but the set of keys is fixed, so it
supports neither feature flags nor custom variables.

```dart
void main() {
  FlavorConfig.initialize(DartDefineLoader.load());
  runApp(const MyApp());
}
```

```bash
flutter run \
  --dart-define=FLAVOR=dev \
  --dart-define=APP_NAME="My App dev" \
  --dart-define=BASE_URL=https://dev.example.com \
  --dart-define=APPLICATION_ID=com.demoflavor.dev \
  --dart-define=ENABLE_LOGGING=true \
  --dart-define=TIMEOUT_SECONDS=30
```

| Define | Type | Required | Default |
|---|---|---|---|
| `FLAVOR` | String | yes | — |
| `APP_NAME` | String | yes | — |
| `BASE_URL` | String | yes | — |
| `APPLICATION_ID` | String | no | unset |
| `IS_PRODUCTION` | bool | no | inferred from the name |
| `ENABLE_LOGGING` | bool | no | `false` |
| `TIMEOUT_SECONDS` | int | no | `30` |

### From a map

`FlavorConfig.fromMap` takes an already-decoded JSON object, which is useful if
you fetch configuration from somewhere else. You can also build a `FlavorConfig`
directly with its constructor — handy in tests.

---

## Reading the configuration

```dart
final config = FlavorConfig.instance;

config.flavor;                        // Flavor
config.appName;                       // String
config.applicationId;                 // String?
config.baseUrl;                       // String, no trailing slash
config.api.timeout;                   // Duration
config.isProduction;                  // bool
config.enableLogging;                 // bool
config.isFeatureEnabled('payment');   // bool — false when unset
config.variable('currency');          // String? — null when unset
```

`FlavorConfig.instance` throws a `StateError` before `initialize` is called.
Use `FlavorConfig.isInitialized` if you need to check first.

---

## Showing a flavor banner

Wrap the `home` of your `MaterialApp` so the banner sits inside the app's
`Directionality`:

```dart
MaterialApp(
  title: config.appName,
  home: FlavorBanner(child: const HomePage()),
)
```

`FlavorBanner` renders its child unchanged when the flavor is production, so it
is safe to leave in release builds. Customize it with `color` and `location`,
or pass `config:` to label a subtree with a specific configuration.

---

## How to Add a Flavor Key / Feature Flag

### A. A new feature flag or custom variable

Add it to the relevant environment file:

```json
{
  "flavor": "dev",
  "appName": "My App dev",
  "applicationId": "com.demoflavor.dev",
  "baseUrl": "https://dev.example.com",
  "enableLogging": true,
  "timeoutSeconds": 30,
  "features": {
    "payment": true,
    "newUiEnabled": true
  },
  "variables": {
    "currency": "USD",
    "supportEmail": "dev-support@example.com"
  }
}
```

Then read it:

```dart
if (config.isFeatureEnabled('newUiEnabled')) {
  // render the new UI
}

final supportEmail = config.variable('supportEmail') ?? 'default@example.com';
```

`features` values must be real JSON booleans. A quoted boolean
(`"payment": "true"`) is a configuration error and throws, so a typo cannot
quietly disable a shipped feature. `variables` values must be strings, numbers
or booleans; numbers and booleans are converted to strings.

### B. A new custom flavor (e.g. `qa`)

1. Create `config/qa.json` with `"flavor": "qa"`.
2. Create the entry point:

```dart
// lib/main_qa.dart
import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'app.dart';

Future<void> main() => bootstrap(Flavor.parse('qa'));
```

3. Add a matching Gradle product flavor and, on iOS, a matching scheme and
   build configurations — see [Android setup](#android-setup) and
   [iOS setup](#ios-setup).

---

## Production safety rules

A `FlavorConfig` whose flavor is marked production **must** have an `https://`
base URL and `enableLogging: false`. Either violation throws an `ArgumentError`
at construction, so a misconfigured production build fails at startup rather
than shipping.

Production is an explicit property, not a guess from the name.
`Flavor.parse` treats `prod`, `production`, `release` and `live` as production
by default; override it for any other name:

```dart
Flavor.parse('live_eu', isProduction: true);   // enforce the rules
Flavor.parse('prod_mirror', isProduction: false); // opt out deliberately
```

In JSON, set `"isProduction": true` alongside `"flavor"`.

---

## How to Run

Pass the entry point with `-t` and the build flavor with `--flavor`:

```bash
flutter run -t lib/main_dev.dart     --flavor dev
flutter run -t lib/main_staging.dart --flavor staging
flutter run -t lib/main_uat.dart     --flavor uat
flutter run -t lib/main.dart         --flavor prod
```

`--flavor` selects the *native* build variant; `-t` selects which Dart
configuration is loaded. They must agree — the `bootstrap` helper above asserts
this at startup.

---

## How to Build

### Android

```bash
flutter build apk       -t lib/main_dev.dart --flavor dev
flutter build apk       -t lib/main.dart     --flavor prod
flutter build appbundle -t lib/main.dart     --flavor prod
```

### iOS

```bash
flutter build ios -t lib/main_dev.dart --flavor dev
flutter build ipa -t lib/main.dart     --flavor prod
```

iOS requires the schemes and build configurations described in
[iOS setup](#ios-setup) first; without them `--flavor` fails with
*"The Xcode project does not define custom schemes."*

---

## Android setup

Define one product flavor per environment in
`android/app/build.gradle.kts`:

```kotlin
android {
    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            applicationId = "com.demoflavor.dev"
            resValue("string", "app_name", "My App dev")
        }
        create("staging") {
            dimension = "default"
            applicationId = "com.demoflavor.staging"
            resValue("string", "app_name", "My App staging")
        }
        create("uat") {
            dimension = "default"
            applicationId = "com.demoflavor.uat"
            resValue("string", "app_name", "My App uat")
        }
        create("prod") {
            dimension = "default"
            applicationId = "com.demoflavor.mobile"
            resValue("string", "app_name", "My App prod")
        }
    }
}
```

For `resValue("string", "app_name", …)` to have any effect, the manifest must
reference it. Edit `android/app/src/main/AndroidManifest.xml`:

```xml
<application
    android:label="@string/app_name"
    ... >
```

A hard-coded `android:label` silently overrides every flavor's `app_name`.

Keep `applicationId` here in step with the `applicationId` in your JSON config:
Gradle decides what is installed, the JSON value is what the app reports.

---

## iOS setup

Flutter maps `--flavor <name>` to an Xcode **scheme** of the same name, plus a
**build configuration** per build mode named `<Mode>-<flavor>`. Both are needed.
A stock Flutter project has only `Runner`/`Debug`/`Profile`/`Release`, so
`--flavor` fails until you add them.

In Xcode (`open ios/Runner.xcworkspace`), for each flavor:

1. **Build configurations** — select the *Runner project* → *Info* →
   *Configurations*. Duplicate `Debug`, `Profile` and `Release` once per
   flavor, naming them exactly `Debug-dev`, `Profile-dev`, `Release-dev`, and
   so on. Flutter matches these names literally.

2. **Bundle id and display name** — select the *Runner target* →
   *Build Settings*, and per configuration set `PRODUCT_BUNDLE_IDENTIFIER`
   (e.g. `com.demoflavor.dev`). For the name under the icon, add a user-defined
   setting `APP_DISPLAY_NAME` per configuration (e.g. `My App dev`) and point
   `Info.plist` at it once:

   ```xml
   <key>CFBundleDisplayName</key>
   <string>$(APP_DISPLAY_NAME)</string>
   ```

   This is the iOS counterpart of Gradle's `resValue("string", "app_name", …)`
   plus `android:label="@string/app_name"`. Keeping the bundle id in step with
   each flavor's `applicationId` is what lets the flavors coexist on one device.

3. **Scheme** — *Product* → *Scheme* → *Manage Schemes* → duplicate `Runner`
   and rename it to the flavor (`dev`). Mark it **Shared** so it is committed
   under `ios/Runner.xcodeproj/xcshareddata/xcschemes/`. In *Edit Scheme*,
   point Run at `Debug-dev`, Profile at `Profile-dev`, and
   Archive/Release at `Release-dev`.

Then verify:

```bash
cd ios && xcodebuild -list
flutter build ios --no-codesign -t lib/main_dev.dart --flavor dev
```

> The bundled [`example/`](example) has both sides wired up: Android product
> flavors in [`android/app/build.gradle.kts`](example/android/app/build.gradle.kts),
> and the matching Xcode configurations and shared schemes in
> [`ios/Runner.xcodeproj`](example/ios/Runner.xcodeproj) — the same four
> flavors, bundle ids and app names on each platform.

---

## Configuration values are not secrets

Whether they arrive from a bundled JSON asset or from `--dart-define`, these
values are embedded in the shipped binary and can be extracted from any
released APK or IPA. Treat them as public.

Never put API keys, tokens, signing credentials or passwords in a flavor
config. Fetch those at runtime from a server you control, or read them from the
platform keystore/keychain.
