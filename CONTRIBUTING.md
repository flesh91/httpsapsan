# Contributing

Bug reports, ideas, translations and code are welcome, in English or Ukrainian.

## Reporting a bug

Open an [issue](../../issues) with the phone, the Android version, the version of HttpSapsan and what you did. Remove tokens, cookies and personal data from logs, HAR files and pictures first.

If the bug lets someone read another person's traffic, get into desktop mode without the code, or take the certificate's key, please do not open an issue. Use **Security → Report a vulnerability** in this repository.

## Building

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or later, the Android SDK with an NDK, JDK 17 or later, and Rust from [rustup](https://rustup.rs). The Gradle build compiles the Rust core by itself.

```sh
rustup target add aarch64-linux-android x86_64-linux-android
cd app
flutter build apk --release --flavor free --target-platform android-arm64
```

The APK is `app/build/app/outputs/flutter-apk/app-free-release.apk`. Without a key of your own (`app/android/free-key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`) it is signed with the debug key, so it does not install over the APK from Releases.

How the parts fit together is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Before a pull request

```sh
(cd core && cargo test)
(cd app && flutter analyze lib test)
(cd app && flutter test)
(cd app && flutter test --flavor play test/play_test.dart)
node scripts/check-l10n.js
```

- Keep one change in one pull request, and say what it does for the person who uses the app.
- For something large, open an issue first, so that you do not spend time on what will not fit.
- After changing `core/src/api`, run `flutter_rust_bridge_codegen generate` (2.11.1) in `app`.
- After changing the dependencies of the core, run `python3 scripts/gen-notices.py`.
- Code for getting around certificate pinning, root detection or other protection of apps is not accepted here.

## Translations

The texts of the app are in `app/lib/l10n/app_<language>.arb`, those of the desktop page in the `L` object at the top of `core/web/app.js`, those of the notifications in `Texts.kt`. `node scripts/check-l10n.js` finds missing and broken ones.

## The licence of your contribution

HttpSapsan is published under [GPL-3.0](LICENSE). By sending a contribution you confirm that you wrote it or have the right to give it, you publish it under GPL-3.0, and you allow flesh91, who maintains HttpSapsan, to use it in versions of HttpSapsan under other terms too, paid ones included. You keep the copyright to your work.
