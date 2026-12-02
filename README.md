# TT Fuel

The Android phone app owners and managers use to run their fuel company's stations, backed by [`ttfuel-api`](../ttfuel-api). Burmese-first, online-only (see `../docs/adr/ttfuel_app/`).

## Flavors

There are two build flavors. They install side by side and can't be confused.

| | `dev` | `prod` |
|---|---|---|
| Application ID | `com.tttech.ttfuel.dev` | `com.tttech.ttfuel` |
| Name on the phone | TT Fuel Dev | TT Fuel |
| Launcher icon | logo with a red DEV banner | logo |
| API base URL | `http://10.0.2.2:3000/api/v1` (the Mac, as the emulator sees it) | `https://api.ttfuel.example/api/v1`, a **placeholder** |
| Plain HTTP | allowed | not allowed (HTTPS only) |
| Firebase | none | `android/app/src/prod/google-services.json` |

Every `flutter run` and `flutter build` needs `--flavor dev` or `--flavor prod`. A dev build can point at another API with `--dart-define=API_BASE_URL=…`; prod ignores it and always uses `prodApiBaseUrl` in `lib/flavor.dart`.

The prod URL is a placeholder until the real API is hosted. Replace `prodApiBaseUrl` in `lib/flavor.dart` when it is.

### Dev and prod at a glance

Files to change:

| For | File | What |
|---|---|---|
| Dev against the local API | nothing | the default `http://10.0.2.2:3000/api/v1` is the Mac's `localhost:3000` as the emulator sees it |
| Prod against your server | `lib/flavor.dart` | set `prodApiBaseUrl` to the server's HTTPS URL ending in `/api/v1`, and drop the `PLACEHOLDER` comment |
| Signing the prod APK | `android/key.properties` (git-ignored) | copy `android/key.properties.example` and fill it in (see "Releasing") |

Run and build:

```bash
flutter run --flavor dev                                    # emulator, local API
flutter run --flavor dev --dart-define=API_BASE_URL=http://<Mac LAN IP>:3000/api/v1   # phone, local API
flutter run --flavor prod --release                         # your server

flutter build apk --flavor dev --release                    # build/app/outputs/flutter-apk/app-dev-release.apk (debug key)
flutter build apk --flavor prod --release                   # build/app/outputs/flutter-apk/app-prod-release.apk (release key)
```

Firebase is set up for prod only. The dev application ID has no Firebase app, so `android/app/build.gradle.kts` skips the google-services step for dev. To add Firebase to dev, register `com.tttech.ttfuel.dev` in the Firebase console, put its `google-services.json` in `android/app/src/dev/`, and remove that skip.

## Running the dev flavor

Start `ttfuel-api` on the Mac first, listening on port 3000 on all interfaces (so a phone on the LAN can reach it too).

### On the Android emulator

```sh
flutter emulators --launch <emulator id>   # `flutter emulators` lists them
flutter run --flavor dev
```

The emulator reaches the Mac at `10.0.2.2`, which is the dev default, so nothing else is needed.

### On a physical phone

1. Turn on Developer options and USB debugging on the phone, connect it by USB, and accept the prompt. `flutter devices` should list it.
2. Put the phone and the Mac on the same Wi-Fi, and find the Mac's LAN IP: `ipconfig getifaddr en0`.
3. Run with that IP:

   ```sh
   flutter run --flavor dev --dart-define=API_BASE_URL=http://<Mac LAN IP>:3000/api/v1
   ```

If sign-in says there is no connection, check that the Mac's firewall lets port 3000 in and that the API is listening on `0.0.0.0`, not `127.0.0.1`.

## Running the prod flavor

The prod flavor talks only to HTTPS, so it can't reach a dev API on the Mac.

```sh
flutter run --flavor prod --release                          # on the emulator or a connected phone
flutter build apk --flavor prod --release                    # build/app/outputs/flutter-apk/app-prod-release.apk
flutter install --flavor prod --release                      # install that APK on a connected phone
```

A prod release build needs the release key (see below): without `android/key.properties` it fails with an error saying so. Dev release builds and debug builds don't need it; they are signed with the debug key.

## Releasing

A prod APK to share internally is signed with the release key. The key and its passwords never go in the repo: `android/key.properties`, `*.jks` and `*.keystore` are git-ignored.

### One-time: create the release key

Do this once, on the machine that builds releases. Keep the keystore and its passwords somewhere safe, such as a password manager, with a backup. If the key is lost, phones with the app installed can't take updates signed by a new one; they must uninstall first.

1. Create the keystore outside the repo:

   ```sh
   mkdir -p ~/keys
   keytool -genkeypair -v -keystore ~/keys/ttfuel-release.jks \
     -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias ttfuel
   ```

   It asks for a password and a name. With PKCS12 the key password is the same as the keystore password.

2. Copy `android/key.properties.example` to `android/key.properties` and fill it in. `storeFile` is an absolute path, or relative to `android/app`.

### Before a real release: the API URL

The prod API URL in `lib/flavor.dart` is still a **placeholder**. A prod release built with it can't reach a real server. Replace `prodApiBaseUrl` (and drop its `PLACEHOLDER` comment) once the API is hosted; prod takes its URL from there only. Until then the build prints a warning.

### Build the signed prod APK

```sh
flutter build apk --flavor prod --release
```

The APK is `build/app/outputs/flutter-apk/app-prod-release.apk`. The build fails if `android/key.properties` is missing, and prints a `WARNING:` while it still uses the placeholder URL. To check which key signed it:

```sh
"$ANDROID_HOME"/build-tools/<version>/apksigner verify --print-certs build/app/outputs/flutter-apk/app-prod-release.apk
```

## Tests

```sh
flutter analyze
dart run tool/check_strings.dart   # duplicate or missing translations, glossary words, picker overflow
flutter test
```

`flutter test` runs only `test/`: widget and unit tests with the API faked. It never touches a network.

### Integration test against the dev API

`integration_test/dev_api_test.dart` drives the real app against the real dev API, once as the test owner and once as the test manager. Each run records a buy and checks the tank's stock on Home goes up by 1 L, deletes it and checks the stock goes back, adds an employee, records a sell against them and an expense, deletes the sell and the expense, then makes the employee inactive.

It is run by hand, never in CI, and **it changes dev data**: the deleted transactions stay in the list as Deleted, and each run leaves an inactive employee named `Integration test employee <timestamp>`. Point it only at the dev API.

1. Start `ttfuel-api` on the Mac (see "Running the dev flavor") and an Android emulator or phone.
2. Run `tool/seed_dev_accounts.sh`. Through the admin panel (`../ttfuel-admin-panel`, which must use a `*_test` database) it creates a test company with an owner, a manager, a station, a stocked fuel tank and a fuel pump, and writes the git-ignored `integration_test/dev_accounts.json`. It is safe to re-run and keeps the passwords it made the first time. To use other accounts instead, copy `integration_test/dev_accounts.example.json` and fill it in by hand; `dev_accounts.json` is never committed.
3. On the emulator, forward the API: `adb reverse tcp:3000 tcp:3000` (the seeded file uses `http://localhost:3000/api/v1`). On a phone, set `API_BASE_URL` to `http://<Mac LAN IP>:3000/api/v1`.
4. Run it:

   ```sh
   flutter test integration_test/dev_api_test.dart --flavor dev \
     --dart-define-from-file=integration_test/dev_accounts.json \
     -d <device id>   # `flutter devices` lists them
   ```

   Add `--plain-name owner` or `--plain-name manager` to run one role only. Without the file, the test stops at once and names the missing keys.

## Branding

- `assets/branding/logo_primary.png`: the logo on TT Fuel blue. Shown on the sign-in screen and the native splash (on a `#16569C` background in light and dark mode). The launcher icons are made from it too: an adaptive icon (its white and yellow mark on `#16569C`) plus legacy icons for Android 7.
- `assets/branding/logo_transparent.png`: the logo on transparent. Not shown in the app; kept as a source file.
- The theme (`lib/theme.dart`) is Material 3, seeded from `#16569C`, with `#FDBB5C` as a sparing accent. It follows the phone's light or dark setting.

The icon and splash PNGs under `android/app/src/*/res` were generated from `logo_primary.png` (the Android 12+ splash at 90% inside a brand-blue square, so the round mask never clips the mark). If the logo changes, regenerate them at the same names and sizes.
