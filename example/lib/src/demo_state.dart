import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

import 'strings.dart';

/// Each position uses a player shape with free space in that direction, since
/// a 16:9 video fills a 16:9 player completely.
enum VideoPosition {
  center(Alignment.center, 16 / 9, Icons.center_focus_strong_rounded),
  top(Alignment.topCenter, 1.25, Icons.vertical_align_top_rounded),
  bottom(Alignment.bottomCenter, 1.25, Icons.vertical_align_bottom_rounded),
  left(Alignment.centerLeft, 2.2, Icons.align_horizontal_left_rounded),
  right(Alignment.centerRight, 2.2, Icons.align_horizontal_right_rounded);

  const VideoPosition(this.alignment, this.playerRatio, this.icon);
  final Alignment alignment;
  final double playerRatio;
  final IconData icon;

  String label(Strings s) => switch (this) {
    center => s.center,
    top => s.top,
    bottom => s.bottom,
    left => s.left,
    right => s.right,
  };
}

/// Facts about the open video, read from its location and its decoder.
class MediaInfo {
  MediaInfo.from(String location) {
    final segments = Uri.tryParse(location)?.pathSegments ?? const <String>[];
    final file = segments.lastWhere((s) => s.isNotEmpty, orElse: () => '');
    final dot = file.lastIndexOf('.');
    final hasFormat = dot > 0 && file.length - dot <= 6;
    format = hasFormat ? file.substring(dot + 1).toUpperCase() : null;
    title = (hasFormat ? file.substring(0, dot) : file)
        .split(RegExp(r'[\s_\-+.]+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  /// Empty when the link has no file name.
  late final String title;
  late final String? format;

  /// `720p` for common widescreen sizes, otherwise width × height.
  static String? resolution(Size? size) {
    if (size == null || size.isEmpty) return null;
    final ratio = size.longestSide / size.shortestSide;
    return (ratio - 16 / 9).abs() < .02
        ? '${size.shortestSide.round()}p'
        : '${size.width.round()} × ${size.height.round()}';
  }
}

/// Everything the example screen can change. Only [source] opens a video.
class DemoState extends ChangeNotifier {
  static const sampleLocation = 'assets/golden_hour.mp4';
  static const sample = SmartVideoSource.asset(sampleLocation);

  SmartVideoSource source = sample;
  List<SmartVideoQuality> qualities = const [];
  MediaInfo media = MediaInfo.from(sampleLocation);
  Size? videoSize;

  SmartVideoStyle style = SmartVideoStyle.classic;
  VideoPosition position = VideoPosition.center;
  bool glass = true, loop = false;

  bool get isSample => source == sample;
  Strings get strings => Strings.english;

  void openLinks(Map<String, String> links) {
    qualities = [
      for (final link in links.entries)
        SmartVideoQuality(link.key, SmartVideoSource.network(link.value)),
    ];
    _open(qualities.first.source, links.values.first);
  }

  void openSample() {
    qualities = const [];
    _open(sample, sampleLocation);
  }

  void _open(SmartVideoSource next, String location) {
    if (next != source) videoSize = null;
    source = next;
    media = MediaInfo.from(location);
    notifyListeners();
  }

  void videoReady(VideoPlayerController controller) =>
      _update(() => videoSize = controller.value.size);

  /// Themes decide whether they look best as glass. The switch overrides it.
  void selectStyle(SmartVideoStyle value) => _update(() {
    style = value;
    glass = value.glass || value == SmartVideoStyle.classic;
  });

  void setPosition(VideoPosition value) => _update(() => position = value);
  void setGlass(bool value) => _update(() => glass = value);
  void setLoop(bool value) => _update(() => loop = value);

  void _update(VoidCallback change) {
    change();
    notifyListeners();
  }
}
