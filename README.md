# video_player_smart

Flutter video controls by **Panha** · 0.1.0

Play a Flutter asset, a direct media URL or a local file. The widget owns the underlying [video_player](https://pub.dev/packages/video_player) controller and presents a seek bar, ten-second jumps, mute, speed, replay and in-app fullscreen controls.

## Run the demo

Use Flutter 3.47 or newer with Dart 3.13 or newer. This version uses Flutter’s [material_ui](https://pub.dev/packages/material_ui) library. The example was tested with Flutter 3.50.4 and Dart 3.14.4.

In the extracted `video_player_smart` folder, run the following commands.

```sh
flutter pub get
cd example
flutter run -d chrome
```

For a phone, run `flutter devices` and replace `chrome` with the device ID. The example includes Android, iOS, macOS and web projects. The bundled clip plays without a streaming service. Select **Open URL** to test a direct HTTPS media link.

## Add to your app

Place the extracted package beside your app directory. Add these entries under the app’s existing `dependencies` key in `pubspec.yaml` and run `flutter pub get`. Adjust the relative path if needed. This is a local package.

```yaml
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.14.0
  video_player_smart:
    path: ../video_player_smart
```

Use `MaterialApp` from `package:material_ui/material_ui.dart`. For an existing project using the legacy Material library, see the [Flutter Material UI migration guide](https://pub.dev/packages/material_ui#migrating-existing-code-to-this-package) before mixing the two widget libraries.

### Play an asset

Copy `example/assets/golden_hour.mp4` into `assets/` in your app. Merge these settings into the existing `flutter` section.

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/golden_hour.mp4
```

A complete minimal app follows.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

void main() {
  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SmartVideoPlayer(
            source: SmartVideoSource.asset('assets/golden_hour.mp4'),
            glass: true,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      ),
    ),
  );
}
```

### Play a direct URL

```dart
Widget remoteVideo(String mediaUrl) {
  return SmartVideoPlayer(
    source: SmartVideoSource.network(mediaUrl),
    aspectRatio: 16 / 9,
    labels: SmartVideoLabels.khmer,
    onCompleted: () => debugPrint('Playback finished'),
    onError: () => debugPrint('Playback failed'),
  );
}
```

Pass the media URL itself. A YouTube, Facebook or other watch page requires a provider-specific player. Media formats and streaming protocols depend on the target player. The controls are designed for on-demand video. Seeking is hidden for sources without a positive duration.

### Play a native file

```dart
Widget pickedVideo(String readablePath) => SmartVideoPlayer(
  source: SmartVideoSource.file(readablePath),
);
```

Use a readable filesystem path from your app’s storage or a file picker. The package does not request permissions. Local file paths are unavailable in web builds.

## Customization

| Property | Default | Behavior |
| --- | --- | --- |
| `source` | Required | Asset, network or local file. Changing the source starts a new session. |
| `autoPlay` | `false` | Start after loading a new source. Browsers can restrict autoplay. |
| `startMuted` | `false` | Start a new source at zero volume. |
| `looping` | `false` | Change repeat mode at any time without reloading. |
| `aspectRatio` | Native when ready | Set a positive ratio for a stable viewport. Video stays uncropped. |
| `glass` | `false` | Clip a blur effect to the play button. High contrast and reduced motion disable the blur. |
| `accentColor` | `0xFFC6FC72` | Seek bar and progress indicators. |
| `borderRadius` | Zero | Inline corner radius. |
| `labels` | English | Use `SmartVideoLabels.khmer` or provide custom messages and tooltips. |
| `onReady` | Optional | Receives the initialized controller for commands or observation. |
| `onCompleted` | Optional | Fires when the playback state becomes completed, including a seek to the end. |
| `onError` | Optional | Fires once per failed attempt. The overlay offers a retry. |

The widget releases its controller on replacement, failure or removal. A controller received from `onReady` is borrowed. Do not initialize, dispose or reuse it after the session ends. If you attach a listener, remove it when you stop observing. The convenience method `SmartVideoSource.createController()` creates a separate controller owned by the caller.

Network sources accept an optional `headers` map on supported platforms. Keep it immutable and avoid logging private headers or signed URLs. On the web, custom headers on the underlying media element are unavailable. Initialization times out after 30 seconds. Retry loads a fresh controller and waits for the user to press play.

## Controls

- Tap Play, Pause, Replay or either ten-second jump. Drag the slider to preview a time, then release to seek.
- Choose a speed between 0.5× and 2×. Support varies by decoder. Mute and unmute switch between zero and full player volume.
- During playback, tap the video to reveal or hide controls. They fade after three seconds. Accessible navigation keeps them visible.
- With the player surface focused, use Space for play or pause, left and right arrows for ten-second jumps, M for mute and F for fullscreen. Escape and system Back leave fullscreen.
- Fullscreen fills the app window and respects safe areas. It leaves OS orientation, system bars and browser window settings unchanged.
- For a compact embedded preview, give the player at least 112 logical pixels of width. Very small layouts keep only essential controls. A width of 320 or more is recommended for the full toolbar.

## Platform setup

The example already includes network configuration. Check your host app against the [official plugin setup](https://pub.dev/packages/video_player#setup).

| Target | Setup |
| --- | --- |
| Android | Use API 24 or newer. For network video, put `<uses-permission android:name="android.permission.INTERNET" />` directly inside `<manifest>` in `android/app/src/main/AndroidManifest.xml`. |
| iOS | Target iOS 13 or newer. Prefer HTTPS. Verify streaming and audio behavior on a real device. |
| macOS | Enable outgoing connections in the app sandbox. Set `com.apple.security.network.client` to true in the debug and release entitlements. |
| Web | Use a browser-supported codec and a host with the appropriate content type, cross-origin settings and byte-range responses for reliable seeking. |

The package currently targets Android, iOS, macOS and web. The example app uses the SDK’s default demo identifiers and signing settings. Choose your own identifiers and signing configuration before distributing a native app.

## Checks

From the package root, run the following commands.

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test example/lib
flutter analyze
flutter test
cd example
flutter build web
```

The tests simulate the platform interface while using the real Dart controller. To check actual playback, use the demo, scrub the timeline and toggle fullscreen while the clip plays. Switch to a second link and back, then try an inaccessible media URL to verify Retry. See [VALIDATION.md](VALIDATION.md) for the checks performed on this version.
