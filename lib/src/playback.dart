import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'source.dart';

/// Playback state carried over when the same video is reopened.
class Resume {
  const Resume({
    required this.position,
    required this.playing,
    required this.volume,
    required this.speed,
  });
  final Duration position;
  final bool playing;
  final double volume, speed;

  Resume paused() =>
      Resume(position: position, playing: false, volume: volume, speed: speed);
}

/// A single attempt to open a source. A retry or a replacement source always
/// gets a new session, so old asynchronous work cannot update the current UI.
class Playback extends ChangeNotifier {
  Playback({
    required this.source,
    required this.looping,
    required this.startMuted,
    required this.autoPlay,
    required this.onReady,
    required this.onCompleted,
    required this.onError,
    this.resume,
  }) : _last = resume;

  final SmartVideoSource source;
  bool looping;

  /// State to restore while opening. Replaces autoplay and muted start.
  final Resume? resume;
  Resume? _last;

  /// Latest healthy state. Still available after a failure.
  Resume? get snapshot => _last;
  final bool startMuted, autoPlay;
  final ValueChanged<VideoPlayerController> onReady;
  final VoidCallback onCompleted, onError;
  VideoPlayerController? _controller;
  VideoPlayerController get controller => _controller!;
  Timer? _deadline;
  bool _disposed = false;
  bool _completed = false;
  bool ready = false;
  bool failed = false;
  bool get _active => !_disposed && !failed;

  Future<void> start() async {
    // Even a malformed source should report its error after the first build.
    await Future<void>.value();
    if (!_active) return;
    try {
      final player = source.createController();
      _controller = player;
      _deadline = Timer(const Duration(seconds: 30), _fail);
      await player.initialize();
      if (!_active) return;
      final from = resume;
      if (from != null) {
        await player.setVolume(from.volume);
        if (!_active) return;
        await player.setPlaybackSpeed(from.speed);
        if (!_active) return;
        await player.seekTo(from.position);
      } else if (startMuted) {
        await player.setVolume(0);
      }
      if (!_active) return;
      // A parent can change looping while the platform is initializing.
      do {
        await player.setLooping(looping);
      } while (_active && player.value.isLooping != looping);
      if (!_active) return;
      if (player.value.hasError || !player.value.isInitialized) {
        _fail();
        return;
      }
      _deadline?.cancel();
      ready = true;
      _remember(player.value);
      player.addListener(_observe);
    } catch (_) {
      _fail();
      return;
    }
    notifyListeners();
    if (!_active) return;
    onReady(controller);
    if ((resume?.playing ?? autoPlay) && _active) await run((c) => c.play());
  }

  void _observe() {
    if (!_active) return;
    final value = controller.value;
    if (value.hasError) {
      _fail();
      return;
    }
    _remember(value);
    final justCompleted = !_completed && value.isCompleted;
    _completed = value.isCompleted;
    if (justCompleted) onCompleted();
  }

  void _remember(VideoPlayerValue value) => _last = Resume(
    position: value.position,
    playing: value.isPlaying,
    volume: value.volume,
    speed: value.playbackSpeed,
  );

  void _fail() {
    if (!_active) return;
    _deadline?.cancel();
    failed = true;
    ready = false;
    _release();
    notifyListeners();
    onError();
  }

  void updateLoop(bool value) {
    looping = value;
    if (ready) unawaited(run((c) => c.setLooping(value)));
  }

  Future<void> run(Future<void> Function(VideoPlayerController) command) async {
    if (!ready || !_active) return;
    try {
      await command(controller);
    } catch (_) {
      _fail();
    }
  }

  void toggle() =>
      unawaited(run((c) => c.value.isPlaying ? c.pause() : c.play()));

  Future<void> seek(Duration target) async {
    if (!ready || controller.value.duration <= Duration.zero) return;
    final end = controller.value.duration;
    final bounded = target < Duration.zero
        ? Duration.zero
        : target > end
        ? end
        : target;
    await run((c) => c.seekTo(bounded));
  }

  void skip(int seconds) {
    if (!ready) return;
    unawaited(seek(controller.value.position + Duration(seconds: seconds)));
  }

  void mute() => unawaited(run((c) => c.setVolume(c.value.volume > 0 ? 0 : 1)));

  void _release() {
    final player = _controller;
    if (player == null) return;
    _controller = null;
    player.removeListener(_observe);
    unawaited(_disposePlayer(player));
  }

  Future<void> _disposePlayer(VideoPlayerController player) async {
    try {
      await player.dispose();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'video_player_smart',
          context: ErrorDescription('while releasing a video player'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ready = false;
    _deadline?.cancel();
    _release();
    super.dispose();
  }
}

String formatTime(Duration value) {
  String pair(int n) => n.toString().padLeft(2, '0');
  final seconds = value.isNegative ? 0 : value.inSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds ~/ 60) % 60;
  final prefix = hours == 0 ? '$minutes' : '$hours:${pair(minutes)}';
  return '$prefix:${pair(seconds % 60)}';
}
