# TT Fuel

The Android phone app owners and managers use to run their fuel company's stations, backed by [`ttfuel-api`](../ttfuel-api). Burmese-first, online-only (see `docs/adr/`).

## Flavors

There are two build flavors. They install side by side and can't be confused.

| | `dev` | `prod` |
|---|---|---|
| Application ID | `com.tttech.ttfuel.dev` | `com.tttech.ttfuel` |
| Name on the phone | TT Fuel Dev | TT Fuel |
| Launcher icon | logo with a red DEV banner | logo |
| API base URL | `http://10.0.2.2:3000/api/v1` (the Mac, as the emulator sees it) | `https://api.ttfuel.example/api/v1`, a **placeholder** |
| Plain HTTP | allowed | not allowed (HTTPS only) |

Every `flutter run` and `flutter build` needs `--flavor dev` or `--flavor prod`. Any build can point at another API with `--dart-define=API_BASE_URL=…`.

The prod URL is a placeholder until the real API is hosted. Replace `prodApiBaseUrl` in `lib/flavor.dart` when it is, or pass `--dart-define=API_BASE_URL=https://…` to the build.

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

Release builds are signed with the debug key for now.

## Tests

```sh
flutter analyze
flutter test
```

## Branding

- `assets/branding/logo_primary.png`: the logo on TT Fuel blue. The launcher icons are made from it: an adaptive icon (its white and yellow mark on `#16569C`) plus legacy icons for Android 7.
- `assets/branding/logo_transparent.png`: the logo on transparent. Shown on the sign-in screen and the native splash.
- The theme (`lib/theme.dart`) is Material 3, seeded from `#16569C`, with `#FDBB5C` as a sparing accent. It follows the phone's light or dark setting.

The icon and splash PNGs under `android/app/src/*/res` were generated from these two files. If the logo changes, regenerate them at the same names and sizes.
