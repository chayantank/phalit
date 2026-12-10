# Building Phalit from source

## Requirements

| Tool | Version |
|---|---|
| Rust | stable, 1.92 or later, with a C compiler (the Swiss Ephemeris is compiled from source) |
| Flutter | 3.50.1, stable channel (Dart 3.14) |
| Windows builds | Visual Studio 2022 with "Desktop development with C++"; Inno Setup 6 for the installer |
| macOS builds | Xcode with command-line tools, and CocoaPods |
| Android builds | Android SDK through Android Studio or the command-line tools, and Java 21. The Android NDK version is the one Flutter selects; Flutter downloads it if needed. |

To check your setup, run `flutter doctor`.

## Run the tests

```sh
cargo test --release --manifest-path engine_rs/Cargo.toml
cargo test --release --manifest-path report_rs/Cargo.toml
cd app
flutter pub get
flutter analyze
```

The atlas tests in `engine_rs` run only when they can find the atlas. To include them, set
`ATLAS_DB=$PWD/app/assets/atlas/places_ship.sqlite` (run from the repository root).

To remake the README screenshots (macOS), run `cargo build --release --manifest-path rust/Cargo.toml`, then
`SHOTS=1 flutter test test/screenshots/readme_shots_test.dart`, both in `app/`. The raw images go to `app/build/readme_shots`.

## Build the app

All commands run in `app/`. The Rust core is built automatically as part of the Flutter build.

```sh
cd app
flutter build windows --release                                  # Windows
flutter build macos --release                                    # macOS
flutter build apk --release --target-platform android-arm64      # Android
```

Notes:

- **Windows installer:** after the Windows build, run Inno Setup on the script in `app/windows/installer/`, for
  example `iscc /DAppVersion=1.0.0 app\windows\installer\<script>.iss`. The installer is written to
  `app/build/installer/`. Flutter does not bundle the Microsoft C++ runtime. The release workflow copies
  `msvcp140.dll`, `vcruntime140.dll` and `vcruntime140_1.dll` next to `app.exe` so that the app starts on a clean
  PC.
- **macOS:** the first build installs CocoaPods dependencies. If Xcode has just been installed or updated, run
  `sudo xcodebuild -runFirstLaunch` once. Some newer Xcode versions damage Rust libraries when they strip symbols.
  `app/rust/Cargo.toml` turns stripping off for build scripts for this reason.
- **Android:** release builds are signed with the debug key unless you provide your own upload key. The release
  workflow builds the 64-bit ARM APK only.
- **Release builds:** pushing a tag such as `v1.0.0` runs `.github/workflows/release.yml`. It builds all three
  platforms on GitHub's runners and drafts a release with a `SHA256SUMS` file.

## Repository layout

| Folder | Contents |
|---|---|
| `engine_rs/` | The astrology engine in Rust: the Swiss Ephemeris (vendored), charts, vargas, dashas, KP, Jaimini, strengths, panchang, transits, matchmaking and the rule evaluator |
| `report_rs/` | PDF reports, typeset with Typst, with bundled Noto fonts |
| `app/` | The Flutter app, with its Rust bridge in `app/rust/` |
| `content/` | Yogas, readings, reference tables and the glossary, in YAML. Each rule cites its source. |
| `data/geo/` | Time-zone rules for South Asia and the atlas's sources |
| `tools/` | Scripts that rebuild the atlas and the third-party licence notices |
