import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:video_player_smart/video_player_smart.dart';
import 'package:video_player_smart_example/main.dart';
import 'package:video_player_smart_example/src/demo_state.dart';
import 'package:video_player_smart_example/src/widgets/theme_gallery.dart';

class FakeVideo extends VideoPlayerPlatform {
  final sources = <DataSource>[];
  final _events = <StreamController<VideoEvent>>[];
  bool looping = false;

  @override
  Future<void> init() async {}
  @override
  Future<int> createWithOptions(VideoCreationOptions options) async {
    sources.add(options.dataSource);
    _events.add(
      StreamController<VideoEvent>()..add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 24),
          size: const Size(1280, 720),
        ),
      ),
    );
    return _events.length - 1;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId].stream;
  @override
  Future<void> dispose(int playerId) => _events[playerId].close();
  @override
  Future<void> play(int playerId) async {}
  @override
  Future<void> pause(int playerId) async {}
  @override
  Future<void> setLooping(int playerId, bool value) async => looping = value;
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(color: Colors.teal);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = VideoPlayerPlatform.instance;
  late FakeVideo platform;

  setUpAll(() async {
    // The real font, so layout checks match what people see.
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await loader.load();
  });
  setUp(() => VideoPlayerPlatform.instance = platform = FakeVideo());
  tearDown(() => VideoPlayerPlatform.instance = original);

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 1400),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const PlayerDemo());
    await tester.pumpAndSettle();
  }

  SmartVideoPlayer player(WidgetTester tester) =>
      tester.widget(find.byType(SmartVideoPlayer));

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  test('media facts come from the location and the decoder', () {
    final media = MediaInfo.from(
      'https://example.org/a/my-first_clip.webm?t=1',
    );
    expect(media.title, 'My First Clip');
    expect(media.format, 'WEBM');
    expect(MediaInfo.from('https://example.org/').title, '');
    expect(MediaInfo.from('https://example.org/stream').format, isNull);
    expect(MediaInfo.resolution(const Size(3840, 2160)), '2160p');
    expect(MediaInfo.resolution(const Size(1000, 1000)), '1000 × 1000');
    expect(MediaInfo.resolution(null), isNull);
  });

  testWidgets('shows facts about the sample and three themes', (tester) async {
    await open(tester);
    expect(find.text('Golden Hour'), findsOneWidget);
    expect(find.text('Local asset  ·  MP4  ·  720p'), findsOneWidget);
    expect(find.byType(ThemeCard), findsNWidgets(3));
    for (final name in ['Classic', 'Frosted', 'Cinema']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('every theme can be chosen without reloading the video', (
    tester,
  ) async {
    await open(tester, size: const Size(390, 844));
    await tapText(tester, 'View all 11');
    for (final style in SmartVideoStyle.values) {
      final card = find.byWidgetPredicate(
        (w) => w is ThemeCard && w.style == style,
      );
      await tester.scrollUntilVisible(
        card.last,
        120,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(card.last);
      await tester.pumpAndSettle();
      expect(player(tester).style, same(style));
      expect(tester.widget<ThemeCard>(card.last).selected, isTrue);
    }
    await tapText(tester, 'Done');
    expect(find.byType(GridView), findsNothing);
    // A theme outside the usual three stays visible on the page.
    expect(find.text('Candy'), findsOneWidget);
    expect(find.byType(ThemeCard), findsNWidgets(3));
    expect(platform.sources, hasLength(1));
  });

  testWidgets('alignment, glass and loop reach the player', (tester) async {
    await open(tester);
    for (final position in VideoPosition.values.reversed) {
      await tapText(tester, 'Video alignment');
      await tapText(
        tester,
        position.name[0].toUpperCase() + position.name.substring(1),
      );
      expect(player(tester).alignment, position.alignment);
    }
    expect(player(tester).glass, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(player(tester).glass, isFalse);
    await tapText(tester, 'Glass controls');
    expect(player(tester).glass, isTrue);
    await tapText(tester, 'Loop');
    expect(platform.looping, isTrue);
    expect(platform.sources, hasLength(1));
  });

  testWidgets('opens links and returns to the sample', (tester) async {
    await open(tester);
    await tapText(tester, 'Open URL');
    await tapText(tester, 'Open');
    expect(find.text('Enter a valid HTTPS video URL.'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'https://example.org/city_walk.mp4');
    await tester.enterText(fields.at(2), 'https://example.org/city_4k.mp4');
    await tapText(tester, 'Open');
    expect(platform.sources.last.uri, 'https://example.org/city_walk.mp4');
    expect(find.text('City Walk'), findsOneWidget);
    expect(find.text('Network  ·  MP4  ·  720p'), findsOneWidget);
    expect(player(tester).qualities.map((q) => q.label), ['HD', '4K']);
    await tapText(tester, 'Back to sample');
    expect(find.text('Golden Hour'), findsOneWidget);
    expect(player(tester).qualities, isEmpty);
  });

  testWidgets('rotating between layouts keeps the video', (tester) async {
    await open(tester, size: const Size(820, 1180));
    final before = tester.getTopLeft(find.byType(ThemeGallery)).dx;
    tester.view.physicalSize = const Size(1180, 820);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(ThemeGallery)).dx,
      greaterThan(before),
    );
    expect(platform.sources, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits small to large screens', (tester) async {
    for (final size in const [
      Size(320, 568),
      Size(360, 740),
      Size(390, 844),
      Size(844, 390),
      Size(768, 1024),
      Size(1366, 1024),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        await tester.pumpWidget(const SizedBox());
        await open(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$size × $scale');
        await tapText(tester, 'View all 11');
        expect(
          tester.takeException(),
          isNull,
          reason: '$size × $scale gallery',
        );
      }
    }
  });
}
