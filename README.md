# Wiremit

Wiremit is a Flutter demo with a dashboard, a mock wallet setup, and document and selfie verification. The app uses the sample account and seeded transactions bundled with it.

## Set up and run

### What you need

- Flutter 3.41.9 on the stable channel. CI uses this version; the app needs at least Flutter 3.35. Run `flutter doctor` and fix what it reports for the platform you want.
- For Android: Android Studio with the Android SDK, and an emulator or phone on Android 7.0 (API 24) or later. The build uses JDK 17, which comes with Android Studio.
- For iOS: a Mac with Xcode and CocoaPods, and a simulator or iPhone on iOS 13 or later.

### Get the code

```sh
git clone https://github.com/wesmarvel/wiremit.git
cd wiremit
flutter pub get
```

`flutter pub get` in the root folder also fetches `packages/wm_ui`, the app's design-system package, because both are in one pub workspace.

### Run on Android

1. Start an emulator from Android Studio's Device Manager, or connect a phone with USB debugging turned on.
2. Run `flutter devices` to check that Flutter sees it.
3. Run `flutter run`. With more than one device connected, add `-d` and the device ID.

To run a release build, use `flutter run --release`. To get an installable file, run `flutter build apk --release`; the APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Release builds are signed with the debug key, so they install for testing but cannot go to the Play Store.

### Run on iOS

1. Open a simulator with `open -a Simulator`.
2. Run `flutter run`. The first build installs the CocoaPods dependencies and takes a few minutes.

For an iPhone, open `ios/Runner.xcworkspace` in Xcode. Under **Runner → Signing & Capabilities**, choose your team, and change the bundle identifier if Xcode says it is taken. Then connect the phone and run `flutter run`.

### Set up the device

- Showing card details asks for the device's screen lock. Without one, the details stay hidden.
  - Android emulator: set a PIN in **Settings → Security**.
  - iOS Simulator: choose **Features → Face ID → Enrolled**. When the prompt appears, choose **Features → Face ID → Matching Face**.
- The document and selfie steps ask for camera access. Devices without a camera can use the options under **Try the app**.

### Check and test

```sh
flutter analyze
dart format --output=none --set-exit-if-changed lib test packages/wm_ui/lib
flutter test
```

CI runs these checks on Windows.

- The golden images in `test/goldens` were made on Windows. Text renders slightly differently on macOS and Linux, so `test/ui_golden_test.dart` can fail there.
- On Linux, the SQLite tests need the system library: install `libsqlite3-dev`.

### Try the app

- Sign in as the demo user, Rudo Moyo: email `rudo@wiremit.test`, password `Wiremit-Demo-2026`. The sign-in screen shows these details and can fill them in. The app asks for sign-in again after a cold start.
- In **Profile**, choose System, Light, or Dark. Open **Component gallery** to preview the shared widgets.
- In a debug build, **Profile → Demo controls** can fail the next dashboard refresh or selfie check and simulate approval after submission.
- For the mock wallet code, use any six digits other than `000000`. Three incorrect codes end the attempt.
- Use the simulated selfie preview on a device without a camera. The document step also accepts JPG, PNG, and PDF uploads up to 5 MB.

## Launch animation

The intro draws the two-coin Wiremit mark live in 3D. The coins are tossed in, circle each other while the app opens beneath them, then settle into the logo as the wordmark slides out. Then they fly into the logo at the top of the sign-in screen while the intro clears, and that logo takes over in the same place. The intro has no skip control; if the app is still opening after six seconds, it gives way to the app's own loader. With the system Reduce Motion preference the intro does not play.

The same coins are `WmCoinLoader` in `wm_ui`, for waits with nothing else to show. Edit the coin geometry, lighting, and motion in [wm_coin_loader.dart](packages/wm_ui/lib/src/components/wm_coin_loader.dart), and the intro's timing and lockup in [launch_intro.dart](lib/src/ui/screens/launch_intro.dart) and its tokens. [The Blender scene](design/wiremit-intro.blend) is the original design reference; the app no longer uses it.

## Structure

| Path | Role |
| --- | --- |
| `lib/src/ui/screens` | Dashboard, card, activity, profile, gallery, wallet, and identity screens |
| `lib/src/bloc` | Events, states, and `Emitter` handlers |
| `lib/src/data` | DTO mapping, the simulated API, repository, and SQLite |
| `packages/wm_ui/lib/src/components` | Reusable UI components |
| `packages/wm_ui/lib/src/constants` | Spacing, shapes, touch targets, and motion tokens |
| `packages/wm_ui/lib/src/theme` | Material 3 typography and semantic light and dark palettes |

The dashboard reads bundled JSON. SQLite stores balance visibility, appearance, wallet membership, card controls, and verification status. The simulated API runs inside the app.

Camera capture uses an in-memory frame and encodes it away from the UI isolate. AES-GCM encrypts the document before SQLite writes it. The encryption key is kept in device secure storage. The app removes the capture on submission or when the flow is abandoned. Card details require the device’s authentication prompt and are masked again after 30 seconds or when the app is backgrounded.

## UI decisions

The dashboard and flows follow the six wireframes in the brief. The selfie step offers a preview choice before its timed prompts start. The card limit sheet displays a sample USD 500 daily limit. Poppins is bundled with its font license. Text, status, and action colors are checked for 4.5:1 contrast in both themes. [Flutter typography guide](https://docs.flutter.dev/cookbook/design/fonts) · [Flutter accessibility guide](https://docs.flutter.dev/ui/accessibility)

Google Wallet uses the supplied button artwork. The Apple Wallet action uses the platform wording in a Wiremit control for the simulated flow. [Google Wallet brand guidelines](https://developers.google.com/wallet/generic/resources/brand-guidelines) · [Apple Wallet design guidelines](https://developer.apple.com/design/human-interface-guidelines/wallet)

The dashboard shows skeletons during the mock API delay, and the activity screen builds its 1,000 rows on demand. Local verification uses Flutter’s Windows test runner. [AI usage](AI_USAGE.md)
