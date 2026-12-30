import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart' show VideoPlayer;
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:video_player_smart/video_player_smart.dart';
import 'package:video_player_smart/src/playback.dart' show formatTime;

class FakeVideo extends VideoPlayerPlatform {
  bool initialize = true;
  bool playing = false;
  bool looping = false;
  double volume = 1, rate = 1;
  Duration position = Duration.zero;
  Duration duration = const Duration(seconds: 35);
  final streams = <StreamController<VideoEvent>>[];
  final sources = <DataSource>[];
  final disposed = <int>[];

  @override
  Future<void> init() async {}
  @override
  Future<int> createWithOptions(VideoCreationOptions options) async {
    sources.add(options.dataSource);
    final id = streams.length;
    streams.add(StreamController<VideoEvent>(onCancel: () async {}));
    if (initialize) ready(id);
    return id;
  }

  void ready(int id) => streams[id].add(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: duration,
      size: const Size(1280, 720),
    ),
  );
  void fail() => streams.last.addError(
    PlatformException(
      code: 'media-error',
      message: 'secret URL with credentials',
    ),
  );
  void event(VideoEventType type) =>
      streams.last.add(VideoEvent(eventType: type));
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => streams[playerId].stream;
  @override
  Future<void> dispose(int playerId) async {
    disposed.add(playerId);
    await streams[playerId].close();
  }

  @override
  Future<void> play(int playerId) async => playing = true;
  @override
  Future<void> pause(int playerId) async => playing = false;
  @override
  Future<void> setLooping(int playerId, bool value) async => looping = value;
  @override
  Future<void> setVolume(int playerId, double value) async => volume = value;
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async =>
      rate = speed;
  @override
  Future<void> seekTo(int playerId, Duration value) async => position = value;
  @override
  Future<Duration> getPosition(int playerId) async => position;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(color: Colors.teal);
}

const sample = SmartVideoSource.asset('movie.mp4');

Future<void> mount(
  WidgetTester tester, {
  SmartVideoSource source = sample,
  List<SmartVideoQuality> qualities = const [],
  ValueChanged<SmartVideoQuality>? onQualityChanged,
  double width = 400,
  double scale = 1,
  bool loop = false,
  bool auto = false,
  bool muted = false,
  SmartVideoLabels labels = const SmartVideoLabels(),
  bool accessible = false,
  bool rtl = false,
  bool contrast = false,
  bool reduce = false,
  SmartVideoThumbnailBuilder? thumbnailBuilder,
  SmartVideoStyle style = SmartVideoStyle.classic,
  bool? glass = true,
  double? aspectRatio,
  AlignmentGeometry alignment = Alignment.center,
  Color? accentColor,
  ValueChanged<VideoPlayerController>? onReady,
  VoidCallback? onCompleted,
  VoidCallback? onError,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: Size(width, 800),
              highContrast: contrast,
              disableAnimations: reduce,
              accessibleNavigation: accessible,
            ),
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                width: width,
                child: SmartVideoPlayer(
                  source: source,
                  qualities: qualities,
                  onQualityChanged: onQualityChanged,
                  style: style,
                  thumbnailBuilder: thumbnailBuilder,
                  aspectRatio: aspectRatio,
                  alignment: alignment,
                  glass: glass,
                  accentColor: accentColor,
                  startMuted: muted,
                  autoPlay: auto,
                  looping: loop,
                  labels: labels,
                  onReady: onReady,
                  onCompleted: onCompleted,
                  onError: onError,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> tap(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip(label));
  await tester.pump();
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = VideoPlayerPlatform.instance;
  late FakeVideo platform;
  setUp(() {
    platform = FakeVideo();
    VideoPlayerPlatform.instance = platform;
  });
  tearDown(() => VideoPlayerPlatform.instance = original);

  test('time labels handle negative, short and long clips', () {
    expect(formatTime(const Duration(seconds: -2)), '0:00');
    expect(formatTime(const Duration(seconds: 61)), '1:01');
    expect(formatTime(const Duration(seconds: 3601)), '1:00:01');
  });

  test('header order does not change identity', () {
    const a = SmartVideoSource.network(
      'https://example.org/a.mp4',
      headers: {'a': '1', 'b': '2'},
    );
    const b = SmartVideoSource.network(
      'https://example.org/a.mp4',
      headers: {'b': '2', 'a': '1'},
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(const SmartVideoSource.network('https://example.org/a.mp4')),
    );
  });

  testWidgets('play, pause, mute, unmute and bounded skipping', (tester) async {
    await mount(tester);
    expect(platform.sources.single.asset, 'movie.mp4');
    expect(platform.playing, isFalse);
    await tap(tester, 'Play');
    expect(platform.playing, isTrue);
    await tap(tester, 'Mute');
    expect(platform.volume, 0);
    await tap(tester, 'Unmute');
    expect(platform.volume, 1);
    await tap(tester, 'Pause');
    expect(platform.playing, isFalse);
    await tap(tester, 'Back 10 seconds');
    expect(platform.position, Duration.zero);
    await tap(tester, 'Forward 10 seconds');
    expect(platform.position, const Duration(seconds: 10));
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'Forward 10 seconds');
    }
    expect(platform.position, platform.duration);
    await tap(tester, 'Replay');
    expect(platform.position, Duration.zero);
    expect(platform.playing, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(platform.disposed, [0]);
  });

  testWidgets('seeking with a slider commits the requested position', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(platform.position.inSeconds, inInclusiveRange(16, 18));
  });

  testWidgets('speed can be selected from the menu', (tester) async {
    await mount(tester);
    await tap(tester, 'Playback speed');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<double>, '1.5×'));
    await tester.pumpAndSettle();
    await tap(tester, 'Play');
    expect(platform.rate, 1.5);
    await tap(tester, 'Pause');
  });

  testWidgets(
    'autoplay, muted start and loop updates preserve the controller',
    (tester) async {
      await mount(tester, auto: true, muted: true);
      expect(platform.playing, isTrue);
      expect(platform.volume, 0);
      await mount(tester, loop: true);
      expect(platform.looping, isTrue);
      expect(platform.sources, hasLength(1));
      await tap(tester, 'Pause');
    },
  );

  testWidgets('completion emits once, and replay starts a new cycle', (
    tester,
  ) async {
    var count = 0;
    await mount(tester, onCompleted: () => count++);
    await tap(tester, 'Play');
    platform.event(VideoEventType.completed);
    await tester.pump();
    await tester.pump();
    expect(count, 1);
    await tap(tester, 'Replay');
    platform.event(VideoEventType.completed);
    await tester.pump();
    expect(count, 2);
  });

  testWidgets('network headers and file source reach the plugin', (
    tester,
  ) async {
    await mount(
      tester,
      source: const SmartVideoSource.network(
        'https://example.org/clip.mp4',
        headers: {'X-Test': 'sample'},
      ),
    );
    expect(platform.sources.single.httpHeaders['X-Test'], 'sample');
    expect(platform.sources.single.sourceType, DataSourceType.network);
    await mount(tester, source: const SmartVideoSource.file('/tmp/clip.mp4'));
    expect(platform.sources.last.sourceType, DataSourceType.file);
    expect(platform.disposed, [0]);
  });

  testWidgets(
    'invalid URL produces an actionable error without opening the plugin',
    (tester) async {
      var errors = 0;
      await mount(
        tester,
        source: const SmartVideoSource.network('bad input'),
        onError: () => errors++,
      );
      expect(platform.sources, isEmpty);
      expect(errors, 1);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('bad input'), findsNothing);
    },
  );

  testWidgets(
    'loading, failure and retry restore the player without leaking details',
    (tester) async {
      platform.initialize = false;
      await mount(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      platform.fail();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('secret URL'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
      platform.initialize = true;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(platform.disposed, [0]);
      expect(find.byTooltip('Play'), findsOneWidget);
    },
  );

  testWidgets('runtime failure releases playback and exposes retry', (
    tester,
  ) async {
    await mount(tester);
    await tap(tester, 'Play');
    platform.fail();
    await tester.pump();
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    expect(platform.disposed, [0]);
  });

  testWidgets('stalled loads time out', (tester) async {
    platform.initialize = false;
    await mount(tester);
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Retry'), findsOneWidget);
    expect(platform.disposed, [0]);
  });

  testWidgets('replacing a loading source ignores the old request', (
    tester,
  ) async {
    platform.initialize = false;
    var loads = 0;
    await mount(tester, onReady: (_) => loads++);
    await mount(
      tester,
      source: const SmartVideoSource.asset('next.mp4'),
      onReady: (_) => loads++,
    );
    platform.ready(1);
    await tester.pump();
    await tester.pump();
    expect(loads, 1);
    expect(platform.disposed, [0]);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets(
    'fullscreen and system back preserve one player and its position',
    (tester) async {
      await mount(tester);
      final video = tester.element(find.byType(VideoPlayer));
      await tap(tester, 'Forward 10 seconds');
      await tap(tester, 'Fullscreen');
      expect(tester.element(find.byType(VideoPlayer)), same(video));
      expect(find.byTooltip('Exit fullscreen'), findsOneWidget);
      expect(platform.sources, hasLength(1));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fullscreen'), findsOneWidget);
      expect(platform.disposed, isEmpty);
      expect(platform.position.inSeconds, 10);
      expect(tester.element(find.byType(VideoPlayer)), same(video));
    },
  );

  testWidgets('fullscreen removal disposes the controller and overlay', (
    tester,
  ) async {
    await mount(tester);
    await tap(tester, 'Fullscreen');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(platform.disposed, [0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown duration hides the timeline, never divides by zero', (
    tester,
  ) async {
    platform.duration = Duration.zero;
    await mount(tester);
    expect(find.byType(Slider), findsNothing);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('controls hide during playback and are restored on tap', (
    tester,
  ) async {
    await mount(tester, auto: true);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byTooltip('Pause').hitTestable(), findsNothing);
    await tester.tapAt(tester.getCenter(find.byType(SmartVideoPlayer)));
    await tester.pump(const Duration(milliseconds: 220));
    await tap(tester, 'Pause');
    expect(platform.playing, isFalse);
  });

  testWidgets(
    'accessible navigation keeps controls visible and high contrast disables blur',
    (tester) async {
      await mount(tester, accessible: true, auto: true, contrast: true);
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byTooltip('Pause').hitTestable(), findsOneWidget);
      await tap(tester, 'Pause');
    },
  );

  testWidgets(
    'narrow through wide layouts, large text, custom labels and RTL',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(1500, 900));
      const labels = SmartVideoLabels(play: 'Start the video');
      for (final width in <double>[160, 210, 240, 320, 390, 600, 1024, 1440]) {
        await mount(
          tester,
          width: width,
          scale: 2.2,
          labels: labels,
          rtl: true,
        );
        expect(find.byTooltip(labels.play), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('buffering while playing preserves pause and exits cleanly', (
    tester,
  ) async {
    await mount(tester, auto: true);
    platform.event(VideoEventType.bufferingStart);
    await tester.pump();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tap(tester, 'Pause');
    expect(platform.playing, isFalse);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('the app lifecycle only resumes previously playing video', (
    tester,
  ) async {
    await mount(tester, auto: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(platform.playing, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(platform.playing, isTrue);
    await tap(tester, 'Pause');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(platform.playing, isFalse);
  });

  testWidgets(
    'focused video has keyboard playback, mute and fullscreen shortcuts',
    (tester) async {
      await mount(tester);
      await tester.tapAt(
        tester.getTopLeft(find.byType(SmartVideoPlayer)) + const Offset(24, 24),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(platform.playing, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.pump();
      expect(platform.volume, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(platform.position.inSeconds, 10);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Exit fullscreen'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fullscreen'), findsOneWidget);
    },
  );

  test('there are ten named styles besides the default', () {
    expect(SmartVideoStyle.values.first, same(SmartVideoStyle.classic));
    expect(SmartVideoStyle.values.map((s) => s.name).toSet(), hasLength(11));
  });

  for (final style in SmartVideoStyle.values) {
    testWidgets('${style.name} style works at every size', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(1500, 900));
      for (final width in <double>[160, 200, 210, 240, 320, 390, 600, 1440]) {
        for (final scale in <double>[1, 2.2]) {
          await mount(
            tester,
            style: style,
            glass: null,
            width: width,
            scale: scale,
          );
          expect(tester.takeException(), isNull, reason: 'width $width');
        }
      }
      await mount(tester, style: style, glass: null);
      final play = tester.getRect(find.byTooltip('Play'));
      final mute = tester.getRect(find.byTooltip('Mute'));
      expect(play.overlaps(mute), isFalse);
      expect(
        find.byType(BackdropFilter),
        style.glass ? findsNWidgets(2) : findsNothing,
      );
      await tap(tester, 'Play');
      expect(platform.playing, isTrue);
      await tester.tap(find.byType(Slider));
      await tester.pump();
      expect(platform.position.inSeconds, inInclusiveRange(15, 19));
      await tap(tester, 'Pause');
      expect(platform.sources, hasLength(1));
    });
  }

  testWidgets('explicit properties override the style', (tester) async {
    Color? track() =>
        SliderTheme.of(tester.element(find.byType(Slider))).activeTrackColor;
    await mount(tester, style: SmartVideoStyle.frosted, glass: false);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(track(), SmartVideoStyle.frosted.accent);
    await mount(
      tester,
      style: SmartVideoStyle.frosted,
      accentColor: Colors.teal,
    );
    expect(track(), Colors.teal);
    expect(platform.sources, hasLength(1));
  });

  testWidgets('high contrast replaces dark icons with white', (tester) async {
    await mount(
      tester,
      style: SmartVideoStyle.light,
      contrast: true,
      accessible: true,
    );
    for (final icon in tester.widgetList<IconButton>(find.byType(IconButton))) {
      expect(icon.color, Colors.white);
    }
  });

  group('quality menu', () {
    const hd = SmartVideoQuality('HD', sample);
    const uhd = SmartVideoQuality('4K', SmartVideoSource.asset('4k.mp4'));
    const qualities = [
      hd,
      SmartVideoQuality('2K', SmartVideoSource.asset('2k.mp4')),
      uhd,
    ];

    Future<void> choose(WidgetTester tester, String label) async {
      await tap(tester, 'Video quality');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<SmartVideoQuality>, label),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('is hidden without a choice', (tester) async {
      await mount(tester);
      expect(find.byTooltip('Video quality'), findsNothing);
      await mount(tester, qualities: const [hd]);
      expect(find.byTooltip('Video quality'), findsNothing);
    });

    testWidgets('switching in fullscreen keeps the playback state', (
      tester,
    ) async {
      final picked = <SmartVideoQuality>[];
      await mount(tester, qualities: qualities, onQualityChanged: picked.add);
      expect(find.text('HD'), findsOneWidget);
      await tap(tester, 'Mute');
      await tap(tester, 'Forward 10 seconds');
      await tap(tester, 'Play');
      await tap(tester, 'Fullscreen');
      platform.volume = 1;
      platform.playing = false;
      await choose(tester, '4K');
      expect(platform.sources.last.asset, '4k.mp4');
      expect(platform.disposed, [0]);
      expect(platform.position.inSeconds, 10);
      expect(platform.volume, 0);
      expect(platform.playing, isTrue);
      expect(find.text('4K'), findsOneWidget);
      expect(find.byTooltip('Exit fullscreen'), findsOneWidget);
      expect(picked, [uhd]);
      // An app may store the choice as its source without a restart.
      await mount(tester, source: uhd.source, qualities: qualities);
      expect(platform.sources, hasLength(2));
      await tap(tester, 'Pause');
    });

    testWidgets('a paused video stays paused', (tester) async {
      await mount(tester, qualities: qualities, auto: true);
      await tap(tester, 'Pause');
      await choose(tester, '2K');
      expect(platform.sources, hasLength(2));
      expect(platform.playing, isFalse);
    });

    testWidgets('an unplayable quality returns to the previous one', (
      tester,
    ) async {
      final picked = <String>[];
      var errors = 0;
      await mount(
        tester,
        qualities: qualities,
        onQualityChanged: (q) => picked.add(q.label),
        onError: () => errors++,
      );
      await tap(tester, 'Forward 10 seconds');
      await tap(tester, 'Play');
      platform.initialize = false;
      await choose(tester, '4K');
      platform.position = Duration.zero;
      platform.initialize = true;
      platform.fail();
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
      expect(platform.sources.last.asset, 'movie.mp4');
      expect(platform.position.inSeconds, 10);
      expect(platform.playing, isTrue);
      expect(find.text('HD'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      const notice = 'This quality could not be played.';
      expect(find.text(notice), findsOneWidget);
      expect(picked, ['4K', 'HD']);
      expect(errors, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(notice), findsNothing);
      // The previous quality failing as well must not loop.
      platform.fail();
      await tester.pump();
      await tester.pump();
      expect(find.text('Retry'), findsOneWidget);
      expect(platform.sources, hasLength(3));
    });

    testWidgets('a new video resets the choice', (tester) async {
      await mount(tester, qualities: qualities);
      await choose(tester, '4K');
      await mount(tester, source: const SmartVideoSource.asset('next.mp4'));
      expect(platform.sources.last.asset, 'next.mp4');
      expect(platform.sources, hasLength(3));
    });

    testWidgets('fits every style, width and text size', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(1500, 900));
      // The test font is about twice as wide as a real one, so widths just
      // above the point where the total time appears are left out.
      for (final style in SmartVideoStyle.values) {
        for (final width in <double>[160, 240, 289, 305, 320, 360, 480, 1024]) {
          for (final scale in <double>[1, 1.2, 2.2]) {
            await mount(
              tester,
              qualities: qualities,
              style: style,
              width: width,
              scale: scale,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '${style.name} $width $scale',
            );
          }
        }
      }
    });
  });

  testWidgets('video alignment moves the picture inside the player', (
    tester,
  ) async {
    Future<(Rect, Rect)> place(
      AlignmentGeometry alignment,
      double ratio, {
      bool rtl = false,
    }) async {
      await mount(tester, alignment: alignment, aspectRatio: ratio, rtl: rtl);
      return (
        tester.getRect(find.byType(SmartVideoPlayer)),
        tester.getRect(find.byType(VideoPlayer)),
      );
    }

    // A square player leaves room above and below a 16:9 video.
    for (final (alignment, space) in [
      (Alignment.topCenter, 0.0),
      (Alignment.topLeft, 0.0),
      (Alignment.center, .5),
      (Alignment.bottomCenter, 1.0),
      (Alignment.bottomRight, 1.0),
    ]) {
      final (player, video) = await place(alignment, 1);
      expect(video.width, closeTo(player.width, .1));
      expect(video.height, closeTo(player.width * 9 / 16, .1));
      final above = (player.height - video.height) * space;
      expect(video.top - player.top, closeTo(above, .1));
    }
    // A wide player leaves room at the sides.
    for (final (alignment, rtl, space) in [
      (Alignment.centerLeft, false, 0.0),
      (Alignment.center, false, .5),
      (Alignment.centerRight, false, 1.0),
      (AlignmentDirectional.centerStart, true, 1.0),
    ]) {
      final (player, video) = await place(alignment, 3, rtl: rtl);
      expect(video.height, closeTo(player.height, .1));
      final before = (player.width - video.width) * space;
      expect(video.left - player.left, closeTo(before, .1));
    }
    expect(platform.sources, hasLength(1));
  });

  testWidgets('video alignment also applies in fullscreen', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(400, 800));
    await mount(tester, alignment: Alignment.topCenter);
    await tap(tester, 'Fullscreen');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(VideoPlayer)).top, 0);
    await mount(tester, alignment: Alignment.bottomCenter);
    expect(tester.getRect(find.byType(VideoPlayer)).bottom, 800);
  });

  group('motion', () {
    testWidgets('changing style blends for 250 ms and keeps playback', (
      tester,
    ) async {
      Color? track() =>
          SliderTheme.of(tester.element(find.byType(Slider))).activeTrackColor;
      await mount(tester, glass: null);
      await tap(tester, 'Forward 10 seconds');
      await tap(tester, 'Play');
      final video = tester.element(find.byType(VideoPlayer));
      for (final style in SmartVideoStyle.values.skip(1)) {
        final before = track();
        await mount(tester, style: style, glass: null);
        await tester.pump(const Duration(milliseconds: 125));
        if (before != style.accent) {
          expect(track(), isNot(before));
          expect(track(), isNot(style.accent));
        }
        await tester.pump(const Duration(milliseconds: 130));
        expect(track(), style.accent);
        expect(tester.takeException(), isNull);
      }
      expect(tester.element(find.byType(VideoPlayer)), same(video));
      expect(platform.sources, hasLength(1));
      expect(platform.position.inSeconds, 10);
      expect(platform.playing, isTrue);
      await tap(tester, 'Pause');
    });

    testWidgets('play and pause icons cross over in 180 ms', (tester) async {
      await mount(tester);
      await tap(tester, 'Play');
      await tester.pump(const Duration(milliseconds: 90));
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
      await tap(tester, 'Pause');
    });

    testWidgets('buttons shrink while pressed unless motion is reduced', (
      tester,
    ) async {
      for (final (reduce, expected) in [(false, .96), (true, 1.0)]) {
        await mount(tester, reduce: reduce);
        final button = find.byTooltip('Play');
        final press = await tester.startGesture(tester.getCenter(button));
        await tester.pump();
        final scale = tester.widget<AnimatedScale>(
          find.ancestor(of: button, matching: find.byType(AnimatedScale)).first,
        );
        expect(scale.scale, expected);
        await press.cancel();
        await tester.pump(const Duration(milliseconds: 200));
      }
    });

    testWidgets('fullscreen grows from the player, or jumps when reduced', (
      tester,
    ) async {
      await mount(tester);
      final inline = tester.getSize(find.byType(VideoPlayer)).width;
      await tap(tester, 'Fullscreen');
      await tester.pump(const Duration(milliseconds: 140));
      final midway = tester.getSize(find.byType(VideoPlayer)).width;
      await tester.pumpAndSettle();
      final full = tester.getSize(find.byType(VideoPlayer)).width;
      expect(midway, inExclusiveRange(inline, full));
      expect(full, 800);
      // Reopening while the player is still shrinking.
      await tap(tester, 'Exit fullscreen');
      await tester.pump(const Duration(milliseconds: 60));
      await tap(tester, 'Fullscreen');
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(VideoPlayer)).width, 800);
      await tap(tester, 'Exit fullscreen');
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(VideoPlayer)).width, inline);
      await mount(tester, reduce: true);
      await tap(tester, 'Fullscreen');
      expect(tester.getSize(find.byType(VideoPlayer)).width, 800);
      await tap(tester, 'Exit fullscreen');
      expect(tester.getSize(find.byType(VideoPlayer)).width, inline);
      expect(platform.sources, hasLength(1));
    });
  });

  testWidgets('double tapping a side seeks without pausing', (tester) async {
    await mount(tester, auto: true);
    final box = tester.getRect(find.byType(SmartVideoPlayer));
    final right = Offset(box.right - 30, box.top + 40);
    final left = Offset(box.left + 30, box.top + 40);
    Future<void> tapAt(Offset point) async {
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 80));
    }

    await tapAt(right);
    expect(platform.position, Duration.zero);
    await tapAt(right);
    expect(platform.position.inSeconds, 10);
    expect(find.text('+10'), findsOneWidget);
    await tapAt(right);
    expect(platform.position.inSeconds, 20);
    expect(find.text('+20'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('+20'), findsNothing);
    await tapAt(left);
    await tapAt(left);
    expect(platform.position.inSeconds, 10);
    expect(find.text('−10'), findsOneWidget);
    expect(platform.playing, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, 'Pause');
    // A single tap on a side still works after the double tap wait.
    await tester.tapAt(right);
    await tester.pump(const Duration(milliseconds: 100));
    expect(platform.playing, isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(platform.playing, isTrue);
    await tap(tester, 'Pause');
  });

  testWidgets('scrubbing previews a picture and the time', (tester) async {
    final asked = <Duration>[];
    Widget picture(BuildContext context, Duration position) {
      asked.add(position);
      return const ColoredBox(color: Colors.pink, key: Key('preview'));
    }

    await mount(tester, width: 600, thumbnailBuilder: picture);
    final slider = tester.getRect(find.byType(Slider));
    final drag = await tester.startGesture(slider.center);
    await drag.moveBy(const Offset(40, 0));
    await tester.pump();
    final preview = tester.getRect(find.byKey(const Key('preview')));
    expect(asked.last.inSeconds, greaterThan(17));
    expect(preview.bottom, lessThan(slider.center.dy));
    expect(platform.position, Duration.zero);
    await drag.moveBy(const Offset(900, 0));
    await tester.pump();
    final edge = tester.getRect(find.byKey(const Key('preview')));
    final player = tester.getRect(find.byType(SmartVideoPlayer));
    expect(edge.right, lessThanOrEqualTo(player.right));
    await drag.up();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('preview')), findsNothing);
    expect(platform.position, platform.duration);
  });
}
