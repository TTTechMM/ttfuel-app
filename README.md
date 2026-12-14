# TT Fuel

The app owners and managers use to run their fuel company's stations, backed by [`ttfuel-api`](../ttfuel-api): an Android app, and the same code in a browser as the **Web App** (for iPhones and computers). Burmese-first, online-only (see `../docs/adr/ttfuel_app/`).

## Flavors

There are two build flavors. They install side by side and can't be confused.

| | `dev` | `prod` |
|---|---|---|
| Application ID | `com.tttech.ttfuel.dev` | `com.tttech.ttfuel` |
| Name on the phone | TT Fuel Dev | TT Fuel |
| Launcher icon | logo with a red DEV banner | logo |
| API base URL | `http://10.0.2.2:3000/api/v1` (the Mac, as the emulator sees it) | `https://ttfuel-api.tttech-myanmar.com/api/v1` |
| Plain HTTP | allowed | not allowed (HTTPS only) |
| Firebase | none | `android/app/src/prod/google-services.json` |

Every `flutter run` and `flutter build` needs `--flavor dev` or `--flavor prod`. A dev build can point at another API with `--dart-define=API_BASE_URL=…`; prod ignores it and always uses `prodApiBaseUrl` in `lib/flavor.dart`.

### Dev and prod at a glance

Files to change:

| For | File | What |
|---|---|---|
| Dev against the local API | nothing | the default `http://10.0.2.2:3000/api/v1` is the Mac's `localhost:3000` as the emulator sees it |
| Prod against the live API | nothing | `prodApiBaseUrl` in `lib/flavor.dart` is the live API's HTTPS URL, ending in `/api/v1`. If the API moves, change it there and build the app again |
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

## The Web App

The same app built for the browser (`web/`). Android browsers get a screen pointing to the Android app instead (`lib/running_on.dart`); every other browser gets the app, laid out phone-width in a centered column on wide screens. The sign-in is kept in browser storage (`../docs/adr/0001-web-app-token-in-browser-storage.md`), so **the Web App loads no third-party scripts**: build with `--no-web-resources-cdn`, and `web/vercel.json` sets a Content-Security-Policy that enforces it.

Web builds have no flavors: pass `--dart-define=FLAVOR=prod` for prod. Without it the build is dev, and talks to `http://localhost:3000/api/v1`, or `API_BASE_URL` if given.

The API only accepts browser calls from the origins in its `CORS_ORIGINS` (`../ttfuel-api/.env`), so serve the dev Web App on a fixed port that is listed there, such as `http://localhost:8080`.

```bash
flutter run -d web-server --web-port 8080                   # dev, open http://localhost:8080 in Safari
flutter build web --release --no-web-resources-cdn --dart-define=FLAVOR=prod   # build/web
```

Browser storage needs a secure context (HTTPS, or `localhost`). An iPhone opening the dev Web App at the Mac's LAN address over plain HTTP can't sign in; test on an iPhone through HTTPS.

### Deploying to Vercel

The Web App is its own Vercel project, separate from `tttech-website`, on the free Hobby plan for testing and the pilot only (Hobby forbids commercial use): move it to Alibaba Cloud before the first paying company. Vercel has no Flutter, so build here and deploy the output; `web/vercel.json` is copied into it and sends every app path to `index.html`.

```bash
tool/bump_version.sh                                        # or open Web Apps won't offer the update
flutter build web --release --no-web-resources-cdn --dart-define=FLAVOR=prod
cd build/web && vercel deploy --prod                        # first time: links or creates the project
```

`version.json` and `index.html` must never be served from a cache without checking (`web/vercel.json` sees to it): the first is how an open Web App learns it is outdated, the second is what its Update button reloads.

When the Web App's address changes, update it in three places: `CORS_ORIGINS` in the API's environment, and the two links on `tttech-website` (the TT Fuel page and the reset-password page).

## Versions and updates

Sign-in and More show the version, such as `Version 1.0.0 (2)`: `version: 1.0.0+2` in `pubspec.yaml`, compiled into the build. A prod app compares its build number, the part after `+`, with the published one at launch and on return to the app, at most once an hour. When the published one is higher, it offers an update. It never blocks, and a failed check shows nothing. Dev builds never check.

| | Published build number | Update button |
|---|---|---|
| Android app | `https://tttech-myanmar.com/ttfuel/version.json` (`../tttech-website/ttfuel/version.json`, by hand) | opens the TT Fuel download page |
| Web App | `/version.json` at its own address (written by `flutter build web`) | reloads the page |

**Run `tool/bump_version.sh` before every release build** (`tool/bump_version.sh 1.1.0` to change the version too) and commit it. Without it nobody is told about the update.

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

### Build the signed prod APK

```sh
tool/bump_version.sh
flutter build apk --flavor prod --release
```

The APK is `build/app/outputs/flutter-apk/app-prod-release.apk`. The build fails if `android/key.properties` is missing. To check which key signed it:

```sh
"$ANDROID_HOME"/build-tools/<version>/apksigner verify --print-certs build/app/outputs/flutter-apk/app-prod-release.apk
```

### Publish it

Follow "New APK version" in `../tttech-website/README.md`. Its `ttfuel/version.json` goes live in the same commit as the APK, so phones are never told about an update they can't download yet.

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

To run it as the Web App in desktop Safari instead (no Xcode needed): turn on Safari's Develop → Allow Remote Automation and run `safaridriver --enable` once, start `safaridriver -p 4444`, make sure the API's `CORS_ORIGINS` includes `http://localhost:8080`, then:

```sh
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/dev_api_test.dart \
  -d web-server --web-port=8080 --browser-name=safari --driver-port=4444 \
  --dart-define-from-file=integration_test/dev_accounts.json
```

One test also checks that the owner stays signed in when the app starts again, using the device's real storage (browser storage in Safari).

## Branding

- `assets/branding/logo_primary.png`: the logo on TT Fuel blue. Shown on the sign-in screen and the native splash (on a `#16569C` background in light and dark mode). The launcher icons are made from it too: an adaptive icon (its white and yellow mark on `#16569C`) plus legacy icons for Android 7.
- `assets/branding/logo_transparent.png`: the logo on transparent. Not shown in the app; kept as a source file.
- The theme (`lib/theme.dart`) is Material 3, seeded from `#16569C`, with `#FDBB5C` as a sparing accent. It follows the phone's light or dark setting.

The icon and splash PNGs under `android/app/src/*/res` were generated from `logo_primary.png` (the Android 12+ splash at 90% inside a brand-blue square, so the round mask never clips the mark). If the logo changes, regenerate them at the same names and sizes.
