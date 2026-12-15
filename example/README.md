# typed_flavor_config example

A runnable Flutter app showing `typed_flavor_config` across four environments:
`dev`, `staging`, `uat` and `prod`.

## What it demonstrates

- One JSON file per flavor in [`config/`](config), declared as an asset.
- A `bootstrap` helper in [`lib/app.dart`](lib/app.dart) that loads the file for
  the requested flavor, asserts that the file agrees with the entry point, and
  publishes it with `FlavorConfig.initialize`.
- One entry point per flavor (`lib/main.dart` is production).
- `FlavorBanner` labelling every non-production build.
- Android product flavors and matching iOS schemes and build configurations,
  each with a distinct bundle id and app name.

## Run it

```bash
flutter run -t lib/main_dev.dart     --flavor dev
flutter run -t lib/main_staging.dart --flavor staging
flutter run -t lib/main_uat.dart     --flavor uat
flutter run -t lib/main.dart         --flavor prod
```

The `prod` build shows no banner and is required to use HTTPS with logging off —
try setting `"baseUrl"` in [`config/prod.json`](config/prod.json) to an
`http://` URL and it will fail at startup on purpose.

## Platform support

`--flavor` works on Android and iOS, with the same four flavors on both.

| Flavor    | Bundle id / applicationId | App name       |
| --------- | ------------------------- | -------------- |
| `dev`     | `com.demoflavor.dev`      | My App dev     |
| `staging` | `com.demoflavor.staging`  | My App staging |
| `uat`     | `com.demoflavor.uat`      | My App uat     |
| `prod`    | `com.demoflavor.mobile`   | My App prod    |

- **Android** — product flavors in
  [`android/app/build.gradle.kts`](android/app/build.gradle.kts); the manifest
  takes its label from the flavor's `app_name` resource.
- **iOS** — a shared scheme per flavor in
  `ios/Runner.xcodeproj/xcshareddata/xcschemes/`, backed by `Debug-<flavor>`,
  `Profile-<flavor>` and `Release-<flavor>` build configurations that set
  `PRODUCT_BUNDLE_IDENTIFIER` and `APP_DISPLAY_NAME`;
  [`ios/Runner/Info.plist`](ios/Runner/Info.plist) reads the latter through
  `CFBundleDisplayName`.

See the **iOS setup** section of the [package README](../README.md#ios-setup)
for how to reproduce the Xcode side in your own app.
