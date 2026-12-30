# video_player_smart

Flutter video controls by **Panha** · 0.0.1

![Tablet layout with the Classic style](screenshots/tablet.png)

| Player | Styles |
| --- | --- |
| ![Player with glass controls](screenshots/phone.png) | ![Style gallery](screenshots/themes.png) |

![Fullscreen with the Cinema style](screenshots/fullscreen.png)

Play a Flutter asset, a direct media URL or a local file. The widget owns the underlying [video_player](https://pub.dev/packages/video_player) controller and presents a seek bar, ten-second jumps, mute, speed, replay and in-app fullscreen controls.

## Run the demo

Use Flutter 3.47 or newer with Dart 3.13 or newer. This version uses Flutter’s [material_ui](https://pub.dev/packages/material_ui) library. The example was tested with Flutter 3.50.4 and Dart 3.14.4.

Clone the [repository](https://github.com/panhanheb/smart-player-video) and run the following commands in its folder.

```sh
flutter pub get
cd example
flutter run -d chrome
```

For a phone, run `flutter devices` and replace `chrome` with the device ID. The example includes Android, iOS, macOS and web projects. The bundled clip plays without a streaming service. Select **Open URL** to test a direct HTTPS media link. The example uses the Inter font under the SIL Open Font License, included in `example/assets/fonts`.

## Add to your app

Add these entries under the app’s existing `dependencies` key in `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.14.0
  video_player_smart: ^0.0.1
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
    labels: const SmartVideoLabels(play: 'Watch now'),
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
| `qualities` | Empty | Entries for the quality menu. See [HD, 2K and 4K](#hd-2k-and-4k). |
| `onQualityChanged` | Optional | Receives the quality the viewer picked, or the previous one if the player had to return to it. |
| `autoPlay` | `false` | Start after loading a new source. Browsers can restrict autoplay. |
| `startMuted` | `false` | Start a new source at zero volume. |
| `looping` | `false` | Change repeat mode at any time without reloading. |
| `aspectRatio` | Native when ready | Set a positive ratio for a stable viewport. Video stays uncropped. |
| `alignment` | `Alignment.center` | Where the video sits in the player. See [Video position](#video-position). |
| `style` | `SmartVideoStyle.classic` | Look of the controls. See [Styles](#styles). Can be changed during playback. |
| `glass` | From `style` | Blur behind the play button and a colored toolbar. High contrast and reduced motion disable the blur. |
| `accentColor` | From `style` | Seek bar and progress indicators. |
| `borderRadius` | From `style` | Inline corner radius. |
| `thumbnailBuilder` | Optional | Picture shown above the seek bar while scrubbing. See [Scrubbing pictures](#scrubbing-pictures). |
| `labels` | English | Custom messages and tooltips, for your own wording or a translation. |
| `onReady` | Optional | Receives the initialized controller for commands or observation. |
| `onCompleted` | Optional | Fires when the playback state becomes completed, including a seek to the end. |
| `onError` | Optional | Fires once per failed attempt. The overlay offers a retry. |

The widget releases its controller on replacement, failure or removal. A quality change also creates a new controller and calls `onReady` again. A controller received from `onReady` is borrowed. Do not initialize, dispose or reuse it after the session ends. If you attach a listener, remove it when you stop observing. The convenience method `SmartVideoSource.createController()` creates a separate controller owned by the caller.

Network sources accept an optional `headers` map on supported platforms. Keep it immutable and avoid logging private headers or signed URLs. On the web, custom headers on the underlying media element are unavailable. Initialization times out after 30 seconds. Retry loads a fresh controller and waits for the user to press play.

### HD, 2K and 4K

```dart
Widget multiQuality(String hdUrl, String qhdUrl, String uhdUrl) {
  final hd = SmartVideoSource.network(hdUrl);
  return SmartVideoPlayer(
    source: hd, // Played first
    qualities: [
      SmartVideoQuality('HD', hd),
      SmartVideoQuality('2K', SmartVideoSource.network(qhdUrl)),
      SmartVideoQuality('4K', SmartVideoSource.network(uhdUrl)),
    ],
  );
}
```

Each quality needs its own file or URL. The player does not convert or upscale video. The menu appears when there are at least two qualities and the player is at least 289 logical pixels wide, plus 16 for styles with a floating toolbar.

Switching reloads the video at the same position and keeps the speed and volume. If a device cannot play the chosen quality, the player shows a message and returns to the previous one. Many phones and browsers cannot decode every 4K format, so start with HD.

### Video position

```dart
SmartVideoPlayer(
  source: source,
  aspectRatio: 1, // A square player has free space for a wide video
  alignment: Alignment.topCenter,
)
```

Use any Flutter alignment, such as `topCenter`, `bottomCenter`, `centerLeft`, `centerRight` or a corner like `topLeft`. The video is never cropped, so it only moves where the player has free space: up and down in a tall player, left and right in a wide one. Fullscreen uses the same position. To place the whole player on a page, wrap it in an `Align` widget.

### Scrubbing pictures

```dart
SmartVideoPlayer(
  source: source,
  thumbnailBuilder: (context, position) =>
      Image.asset('assets/frames/${position.inSeconds}.jpg', fit: BoxFit.cover),
)
```

The video plugin cannot extract frames, so supply your own pictures. Without a builder, or when it returns null, only the time is shown. The example uses one image that contains 16 frames.

### Styles

```dart
const SmartVideoPlayer(
  source: SmartVideoSource.asset('assets/golden_hour.mp4'),
  style: SmartVideoStyle.neon,
)
```

`classic` is the default. Ten more presets are available.

| Preset | Look |
| --- | --- |
| `frosted` | Blurred button and floating pill toolbar |
| `minimal` | Bare icons, thin seek bar, no handle |
| `cinema` | Red on deep black |
| `neon` | Glowing cyan outline and pink seek bar |
| `light` | White floating toolbar with dark icons |
| `ocean` | Deep blue with an aqua gradient button |
| `sunset` | Orange to magenta gradient button |
| `gold` | Black and gold with fine lines |
| `retro` | Square cream buttons and a chunky seek bar |
| `candy` | Pink with a thick rounded seek bar |

Set `accentColor`, `glass` or `borderRadius` on the player to override that part of a style. Use `SmartVideoStyle.values` for a style picker, or call the `SmartVideoStyle` constructor to make your own. High contrast mode uses black and white controls in every style.

## Controls

- Tap Play, Pause, Replay or either ten-second jump. Drag the slider to preview a time, then release to seek.
- Choose a speed between 0.5× and 2×. Support varies by decoder. Mute and unmute switch between zero and full player volume.
- Double tap the left or right side to jump ten seconds. Keep tapping to go further. A single tap on a side responds after a short wait for the second tap.
- During playback, tap the video to reveal or hide controls. They fade after three seconds. Accessible navigation keeps them visible.
- With the player surface focused, use Space for play or pause, left and right arrows for ten-second jumps, M for mute and F for fullscreen. Escape and system Back leave fullscreen.
- Style changes, icons, button presses and fullscreen are animated. All of this is turned off when the system asks for reduced motion.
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
flutter test
flutter build web
```

The tests simulate the platform interface while using the real Dart controller. To check actual playback, use the demo, scrub the timeline and toggle fullscreen while the clip plays. Switch to a second link and back, then try an inaccessible media URL to verify Retry.
