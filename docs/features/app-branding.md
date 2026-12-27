# Feature walkthrough: app branding

This document explains how the Burrr logo is used across the app and how the Android
launcher icon is built from the source artwork.

## What the user sees

1. On the Android home screen, Burrr uses the dental mirror and probe mark as its app
   icon. It sits on a white background with the mark centered inside the icon safe area.
2. The same mark appears at the start of the **Dashboard** app bar, tinted to match the
   current theme so it stays readable in both light and dark themes.
3. For loading states, the `RotatingLogo` widget shows the dental mark from
   `assets/images/svgs/dental-bur.svg` spinning clockwise in a continuous loop. It is a
   reusable widget; the All entries page uses it while its first load is running. See
   `docs/features/all-entries.md`.
4. The original vector artwork stays at `assets/images/svgs/dental-bur.svg`. The static
   `AppLogo` widget still uses the PNG generated from it, while `RotatingLogo` loads the
   SVG at runtime through `flutter_svg`.

## Files involved

| File | Role |
| --- | --- |
| `assets/images/svgs/dental-bur.svg` | Source logo artwork (dental mirror and probe). |
| `assets/images/app_logo.png` | Transparent 512×512 logo used by the in-app `AppLogo` widget. Tinted at runtime. |
| `lib/core/constants/app_assets.dart` | Holds the bundled asset paths (`AppAssets.appLogo` for the PNG and `AppAssets.appLogoSvg` for the SVG). |
| `lib/app/widgets/app_logo.dart` | Reusable widget that renders the logo with `Image.asset`, applies the theme's `onSurface` color, and exposes the app name as its semantic label. |
| `lib/app/widgets/rotating_logo.dart` | Loading animation widget. Renders the SVG logo with `flutter_svg`, tints it to the theme (or a custom color), and spins it clockwise forever until disposed. |
| `lib/core/constants/app_animation.dart` | Holds the spin duration (`AppAnimation.logoSpinDuration`, 1200 ms per full turn). |
| `lib/core/constants/app_icon_size.dart` | Holds the default in-app logo size (`AppIconSize.appLogo`) and the larger loading-logo default (`AppIconSize.loadingLogo`, 48). |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Shows `AppLogo` as the leading widget in the dashboard `AppBar`. |
| `pubspec.yaml` | Registers `assets/images/app_logo.png` and `assets/images/svgs/dental-bur.svg` under `flutter.assets`, and depends on `flutter_svg`. |

### Android launcher resources

| File | Role |
| --- | --- |
| `android/app/src/main/res/mipmap-*/ic_launcher.png` | Legacy launcher icons for mdpi (48), hdpi (72), xhdpi (96), xxhdpi (144), and xxxhdpi (192). White rounded-square background with the dark mark. |
| `android/app/src/main/res/mipmap-*/ic_launcher_foreground.png` | Adaptive-icon foreground layers (108, 162, 216, 324, 432 px) with the mark inside the adaptive safe zone. |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` | Adaptive icon for Android 8+ using the white background color and foreground layer. |
| `android/app/src/main/res/mipmap-anydpi-v33/ic_launcher.xml` | Android 13+ adaptive icon that also declares a monochrome layer for themed icons. |
| `android/app/src/main/res/values/colors.xml` | Defines the adaptive icon background color (`#FFFFFF`). |

The existing `AndroidManifest.xml` already points `android:icon` at `@mipmap/ic_launcher`,
so no manifest change is needed.

## How the logo flows through the app

```text
assets/images/svgs/dental-bur.svg (source vector)
  ├─ rendered offline to PNGs → Android mipmap resources → home-screen / launcher icon
  ├─ rendered offline to PNG  → assets/images/app_logo.png
  │                              → AppLogo widget
  │                              → Dashboard AppBar leading position
  └─ bundled directly at runtime → RotatingLogo widget (flutter_svg)
                                    → spins via RotationTransition for loading states
```

For the static logo, `AppLogo` loads the bundled PNG and tints it with the theme's
`onSurface` color via `Image`'s `color` (the PNG's alpha channel carries the shape). For the
loading logo, `RotatingLogo` loads the SVG with `SvgPicture.asset`, tints it with a
`ColorFilter` in `BlendMode.srcIn`, and drives a `RotationTransition` from a repeating
`AnimationController`. Its `size`, `duration`, and `color` are optional parameters; by
default it is 48×48, takes 1200 ms per full turn, and uses the theme's `onSurface` color.

Usage in any loading view:

```dart
const Center(child: RotatingLogo())
```

## Edge cases handled

| Situation | Behavior |
| --- | --- |
| Dark theme | Both logo widgets are tinted with `ColorScheme.onSurface`, so they stay visible on dark surfaces. |
| Custom loading color | Pass `color` to `RotatingLogo` to override the theme tint. |
| Removing the loading logo | `RotatingLogo` disposes its `AnimationController` in `dispose()`, so the ticker stops when the widget leaves the tree; changing `duration` updates the spin speed. |
| Android 8+ launcher masks | Adaptive icon foreground keeps the mark within the 66 dp safe-zone circle on a 108 dp canvas. |
| Android 13+ themed icons | The v33 adaptive icon provides the foreground as its monochrome layer. |
| Older Android versions | Legacy mipmap PNGs provide a white rounded-square icon at all densities. |
| Screen readers | `AppLogo` sets `semanticLabel` to `AppStrings.appName` ("Burrr"). |
| Image loading failure | Not expected: the PNG is bundled at build time and registered in `pubspec.yaml`. |

## Tests

| Test file | What it proves |
| --- | --- |
| `test/app/widgets/app_logo_test.dart` | `AppLogo` renders the bundled asset path, default size, and semantic label. |
| `test/app/widgets/rotating_logo_test.dart` | `RotatingLogo` renders the bundled SVG at the default size and theme color, rotates clockwise over time, and honors custom size, color, and duration. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | The dashboard app bar includes `AppLogo`. |

Run the checks with:

```bash
fvm flutter analyze
fvm flutter test
```
