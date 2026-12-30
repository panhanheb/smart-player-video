import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'file_stub.dart' if (dart.library.io) 'file_io.dart';

enum _Kind { asset, network, file }

/// Immutable description of one video. Rebuilding with an equal source keeps
/// the existing playback position. Treat the header map as immutable.
@immutable
class SmartVideoSource {
  /// A direct HTTP(S) media URL. Custom headers depend on platform support.
  const SmartVideoSource.network(this.location, {this.headers = const {}})
    : _kind = _Kind.network,
      package = null;

  /// An asset declared in the app or in the named Flutter [package].
  const SmartVideoSource.asset(this.location, {this.package})
    : _kind = _Kind.asset,
      headers = const {};

  /// A readable local path on Android, iOS, or macOS. Unsupported on web.
  const SmartVideoSource.file(this.location)
    : _kind = _Kind.file,
      package = null,
      headers = const {};

  final _Kind _kind;

  /// Asset key, direct URL, or path.
  final String location;

  /// Optional package supplying the asset.
  final String? package;

  /// Request headers for network sources on supported platforms.
  final Map<String, String> headers;

  /// Creates an uninitialized controller. Direct callers must dispose it.
  VideoPlayerController createController() {
    if (location.trim().isEmpty) {
      throw const FormatException('Empty video source');
    }
    switch (_kind) {
      case _Kind.file:
        return openFile(location);
      case _Kind.asset:
        return VideoPlayerController.asset(location, package: package);
      case _Kind.network:
        final uri = Uri.tryParse(location);
        if (uri == null ||
            !uri.hasAuthority ||
            uri.host.isEmpty ||
            (uri.scheme != 'https' && uri.scheme != 'http')) {
          throw const FormatException('Expected an HTTP(S) video URL');
        }
        return VideoPlayerController.networkUrl(
          uri,
          httpHeaders: Map.unmodifiable(headers),
        );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is SmartVideoSource &&
      _kind == other._kind &&
      location == other.location &&
      package == other.package &&
      mapEquals(headers, other.headers);

  @override
  int get hashCode => Object.hash(
    _kind,
    location,
    package,
    Object.hashAllUnordered(
      headers.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
