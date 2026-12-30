import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'controls.dart';
import 'labels.dart';
import 'playback.dart';
import 'source.dart';

/// Self-contained Flutter video player. Provide a bounded width or height.
/// The player owns and disposes the video controller.
class SmartVideoPlayer extends StatefulWidget {
  const SmartVideoPlayer({
    super.key,
    required this.source,
    this.autoPlay = false,
    this.looping = false,
    this.startMuted = false,
    this.glass = false,
    this.accentColor = const Color(0xffc6fc72),
    this.borderRadius = BorderRadius.zero,
    this.aspectRatio,
    this.labels = const SmartVideoLabels(),
    this.onReady,
    this.onCompleted,
    this.onError,
  }) : assert(
         aspectRatio == null ||
             (aspectRatio > 0 && aspectRatio < double.infinity),
       );

  /// Changing this value releases the old controller and loads the new source.
  final SmartVideoSource source;

  /// Applied when opening a new source. Browser policies may restrict autoplay.
  final bool autoPlay;

  /// Repeat playback. Can be changed while the video is playing.
  final bool looping;

  /// Start each new video with its volume set to zero.
  final bool startMuted;

  /// Enable a clipped blur on the central control, except in high contrast
  /// or when reduced motion is requested.
  final bool glass;

  /// Seek bar and loading indicator color.
  final Color accentColor;

  /// Clipping radius while inline.
  final BorderRadius borderRadius;

  /// Optional fixed viewport ratio. By default follows the video after loading.
  final double? aspectRatio;

  /// Player messages, buttons and accessible names.
  final SmartVideoLabels labels;

  /// Borrowed controller for commands. Do not dispose or initialize it.
  /// Valid until source change, failure or widget removal.
  final ValueChanged<VideoPlayerController>? onReady;

  /// Called once each time playback changes to completed.
  final VoidCallback? onCompleted;

  /// Called once per failed attempt. No source data is exposed.
  final VoidCallback? onError;

  @override
  State<SmartVideoPlayer> createState() => _SmartVideoPlayerState();
}

class _SmartVideoPlayerState extends State<SmartVideoPlayer> {
  late Playback _session;
  final _overlay = OverlayPortalController();
  // Keep the same platform view when moving between inline and fullscreen.
  final _videoKey = GlobalKey();
  LocalHistoryEntry? _back;
  bool _fullscreen = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _open({bool retry = false}) {
    _session = Playback(
      source: widget.source,
      looping: widget.looping,
      startMuted: widget.startMuted,
      autoPlay: !retry && widget.autoPlay,
      onReady: (c) => widget.onReady?.call(c),
      onCompleted: () => widget.onCompleted?.call(),
      onError: () => widget.onError?.call(),
    )..addListener(_refresh);
    unawaited(_session.start());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _retry() {
    if (!_session.failed) return;
    _session.dispose();
    setState(() => _open(retry: true));
  }

  @override
  void didUpdateWidget(SmartVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) {
      _session.dispose();
      _open();
    } else if (widget.looping != oldWidget.looping) {
      _session.updateLoop(widget.looping);
    }
  }

  void _toggleFullscreen() {
    if (_fullscreen) {
      final entry = _back;
      if (entry != null) {
        entry.remove();
      } else {
        _close();
      }
      return;
    }
    final route = ModalRoute.of(context);
    if (route != null) {
      _back = LocalHistoryEntry(
        onRemove: _close,
        impliesAppBarDismissal: false,
      );
      route.addLocalHistoryEntry(_back!);
    }
    setState(() => _fullscreen = true);
    _overlay.show();
  }

  void _close() {
    _back = null;
    if (!mounted || !_fullscreen) return;
    _overlay.hide();
    setState(() => _fullscreen = false);
  }

  @override
  void dispose() {
    _fullscreen = false;
    _back?.remove();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio =
        widget.aspectRatio ??
        (_session.ready ? _session.controller.value.aspectRatio : 16 / 9);
    return OverlayPortal(
      controller: _overlay,
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context) => Positioned.fill(
        child: Material(
          color: Colors.black,
          child: SafeArea(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape):
                    _toggleFullscreen,
              },
              child: FocusScope(autofocus: true, child: _stage()),
            ),
          ),
        ),
      ),
      child: AspectRatio(
        aspectRatio: ratio,
        child: ClipRRect(
          borderRadius: widget.borderRadius,
          child: _fullscreen ? const ColoredBox(color: Colors.black) : _stage(),
        ),
      ),
    );
  }

  Widget _stage() {
    final l = widget.labels;
    final session = _session;
    return Material(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (session.failed)
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l.error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(88, 48),
                      ),
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l.retry),
                    ),
                  ],
                ),
              ),
            )
          else if (!session.ready)
            Center(
              child: CircularProgressIndicator(
                color: widget.accentColor,
                semanticsLabel: l.loading,
                strokeWidth: 3,
              ),
            )
          else ...[
            Center(
              child: AspectRatio(
                aspectRatio: session.controller.value.aspectRatio,
                child: VideoPlayer(session.controller, key: _videoKey),
              ),
            ),
            PlayerControls(
              key: ObjectKey(session),
              session: session,
              labels: l,
              accent: widget.accentColor,
              glass: widget.glass,
              fullscreen: _fullscreen,
              toggleFullscreen: _toggleFullscreen,
            ),
          ],
          if (_fullscreen && !session.ready)
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: IconButton(
                tooltip: l.exit,
                color: Colors.white,
                onPressed: _toggleFullscreen,
                icon: const Icon(Icons.fullscreen_exit_rounded),
              ),
            ),
        ],
      ),
    );
  }
}
