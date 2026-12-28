# Plan: user-selectable theme seed color

Status: **planned, not implemented (2026-12-28).** Owner chose **preset swatches + a custom
color picker**. The custom picker will be hand-built from Flutter primitives so no new
dependency is added. When built, the walkthrough belongs in `docs/features/settings.md`.

## Goal

Let the user choose the seed color that Material 3 `ColorScheme.fromSeed` uses to generate
the app's light and dark color schemes, instead of the single hardcoded teal.

### In scope

- Preset swatches in **Settings → Appearance**: Teal (default, current `0xFF00796B`), Blue,
  Indigo, Purple, Pink, Red, Orange, Amber, Green, Slate.
- A **Custom color…** swatch that opens a picker sheet with a saturation/brightness square,
  a hue slider, a preview, and **Cancel / Apply** buttons.
- Selected preset shows a check mark and ring; a custom color matching a preset highlights
  that preset.
- Choice applies immediately to the whole app (light, dark, bottom nav, sheets, charts),
  persists across launches, and is restored on startup.
- No new packages, no database change, no migration, no sync outbox entry.

### Out of scope

- Android dynamic color / Material You wallpaper colors.
- Launcher icon, splash, and other fixed brand artwork (stay unchanged).
- Per-theme (separate light/dark) color choices.
- Hex text entry in the picker (preview + HSV controls only).

## User experience

Settings → Appearance currently holds the Dark mode switch. Below it, a new **Theme color**
card:

1. Subtitle explaining the color is used to build the app's color scheme.
2. A `Wrap` of circular preset swatches, each with a semantic label.
3. A **Custom color…** swatch at the end that opens a modal bottom sheet:
   - saturation (x) / brightness (y) square for the current hue;
   - horizontal hue bar with a full-spectrum gradient;
   - preview swatch of the selected color;
   - **Cancel** discards edits; **Apply** calls `ThemeCubit.setSeedColor` and closes.
4. First launch (no stored value) uses the current teal.

## Architecture

| Layer | Change |
| --- | --- |
| Domain | New pure-Dart entity `AppThemeColor` with an opaque `argb` int, default teal constant, equality. `ThemeRepository` gains `getThemeColor()` and `setThemeColor(AppThemeColor)`. New use cases `GetThemeColor` and `SetThemeColor` (small callable classes). No Flutter imports. |
| Data | `ThemeLocalDataSource` adds int key `settings.seed_color` in `SharedPreferences`: missing → default teal; stored value → force opaque (`0xFF000000 \| value`). `ThemeRepositoryImpl` wraps the new methods in `BaseRepository.execute`. |
| Presentation | `ThemeState` gains `seedColor` (default teal). `ThemeCubit.loadTheme()` loads dark mode and seed color, handling each result independently so one failure does not discard the other; `setSeedColor(color)` saves then emits ready/failure, matching `setDarkMode`. New `ThemeColorPickerSheet` widget under `settings/presentation/widgets/`, and an extracted theme-color card in `SettingsView`. |
| App | `AppTheme.light(Color seed)` / `AppTheme.dark(Color seed)` replace the static getters. `BurrrApp` passes `state.seedColor` into both, so `BlocBuilder` rebuilds `MaterialApp.router` and the theme animates across the app. |
| Strings | All labels, subtitles, preset names, semantics, and picker buttons added to `AppStrings` first. |
| DI | Register the two new use cases and pass them to the `ThemeCubit` factory in `injection.dart`. |

## Custom picker details

- Hand-built with `CustomPainter` + `GestureDetector` for the SV square, and a gradient
  slider for hue. No package such as `flutter_colorpicker` is added.
- Colour state is `HSVColor`; output converted to an opaque ARGB int.
- Alpha is never editable; seeds are always opaque.
- The seed's hue is preserved when saturation or brightness reaches 0 so dragging back
  restores the colour.

## Edge cases

| Situation | Behavior |
| --- | --- |
| No stored seed color | Default teal is used; nothing is written until the user picks a color. |
| Stored value is invalid/missing | Falls back to default teal. |
| Stored value has non-opaque alpha | Alpha forced to opaque. |
| Read/write failure | `ThemeCubit` calls `addError` and emits failure status; current theme and color stay visible; screen remains usable. |
| One of dark mode / seed color fails to load | The other still applies; failure is reported without reverting a loaded value. |
| Very dark, grey, or arbitrary custom seed | Valid Material 3 scheme via `ColorScheme.fromSeed`; no crash. |
| Custom color equals a preset | That preset is shown selected. |
| Picker cancelled | No cubit call, no write. |
| Color change while on another route or sheet | Whole app recolors because `ThemeCubit` lives above the router. |

## Tests

| Area | Coverage |
| --- | --- |
| `test/app/theme/app_theme_test.dart` | Light and dark themes use the supplied seed color. |
| `theme_local_data_source_test.dart` | Default when missing, read/write round trip, alpha masking. |
| `theme_repository_impl_test.dart` | Success and error mapping for get/set color. |
| `get_theme_color_test.dart`, `set_theme_color_test.dart` | Use case forwarding and failure passthrough. |
| `theme_cubit_test.dart` | `blocTest` for load with color success/failure, independent load failures, and `setSeedColor` success/failure. |
| `settings_view_test.dart` | Presets render, selected preset indicated, tap calls `setSeedColor`, custom opens sheet, Apply calls cubit, Cancel does not. |
| `theme_color_picker_sheet_test.dart` | Gesture updates selection, hue/saturation/brightness behavior, returns color on Apply and null on Cancel. |

## Docs and verification

- Add the implemented walkthrough to `docs/features/settings.md` (files, flows, edge cases,
  tests) and remove the "planned" status here or mark it implemented.
- Run `fvm dart format lib test`, `fvm flutter analyze`, and `fvm flutter test`.
