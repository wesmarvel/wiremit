# Wiremit

Wiremit is a Flutter demo with a dashboard, a mock wallet setup, and document and selfie verification. The app uses the sample account and seeded transactions bundled with it.

## Run locally

Use Flutter stable with an Android device or emulator, or Xcode and CocoaPods for iOS.

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```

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
