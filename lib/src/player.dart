import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'controls.dart';
import 'labels.dart';
import 'playback.dart';
import 'quality.dart';
import 'source.dart';
import 'style.dart';

/// Self-contained Flutter video player. Provide a bounded width or height.
/// The player owns and disposes the video controller.
class SmartVideoPlayer extends StatefulWidget {
  const SmartVideoPlayer({
    super.key,
    required this.source,
    this.qualities = const [],
    this.autoPlay = false,
    this.looping = false,
    this.startMuted = false,
    this.style = SmartVideoStyle.classic,
    this.glass,
    this.accentColor,
    this.borderRadius,
    this.aspectRatio,
    this.alignment = Alignment.center,
    this.labels = const SmartVideoLabels(),
    this.onQualityChanged,
    this.onReady,
    this.onCompleted,
    this.onError,
  }) : assert(
         aspectRatio == null ||
             (aspectRatio > 0 && aspectRatio < double.infinity),
       );

  /// Changing this value releases the old controller and loads the new source.
  final SmartVideoSource source;

  /// Choices for the quality menu, each with its own file or URL. [source] is
  /// played first. Switching keeps the position, speed and volume. If the new
  /// quality fails, the player returns to the previous one.
  final List<SmartVideoQuality> qualities;

  /// Applied when opening a new source. Browser policies may restrict autoplay.
  final bool autoPlay;

  /// Repeat playback. Can be changed while the video is playing.
  final bool looping;

  /// Start each new video with its volume set to zero.
  final bool startMuted;

  /// Look of the controls. Can be changed while the video is playing.
  final SmartVideoStyle style;

  /// Overrides the blur setting of [style]. Blur is always disabled in high
  /// contrast or when reduced motion is requested.
  final bool? glass;

  /// Overrides the seek bar and loading indicator color of [style].
  final Color? accentColor;

  /// Overrides the inline clipping radius of [style].
  final BorderRadius? borderRadius;

  /// Optional fixed viewport ratio. By default follows the video after loading.
  final double? aspectRatio;

  /// Where the video sits when the player is wider or taller than the video,
  /// both inline and in fullscreen. The rest of the player stays black.
  final AlignmentGeometry alignment;

  /// Player messages, buttons and accessible names.
  final SmartVideoLabels labels;

  /// Borrowed controller for commands. Do not dispose or initialize it.
  /// Valid until source or quality change, failure or widget removal. Called
  /// again with the new controller after a quality change.
  final ValueChanged<VideoPlayerController>? onReady;

  /// Called when the viewer picks another quality, and again if the player
  /// has to return to the previous one.
  final ValueChanged<SmartVideoQuality>? onQualityChanged;

  /// Called once each time playback changes to completed.
  final VoidCallback? onCompleted;

  /// Called once per failed attempt. No source data is exposed.
  final VoidCallback? onError;

  @override
  State<SmartVideoPlayer> createState() => _SmartVideoPlayerState();
}

class _SmartVideoPlayerState extends State<SmartVideoPlayer> {
  late Playback _session;
  // Quality chosen by the viewer. Null plays widget.source.
  SmartVideoSource? _chosen;
  // Quality to return to when the chosen one cannot be played.
  SmartVideoSource? _fallback;
  bool _notice = false;
  Timer? _noticeTimer;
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

  SmartVideoSource get _source => _chosen ?? widget.source;

  void _open({bool retry = false, Resume? resume}) {
    _session = Playback(
      source: _source,
      resume: resume,
      looping: widget.looping,
      startMuted: widget.startMuted,
      autoPlay: !retry && widget.autoPlay,
      onReady: (c) => widget.onReady?.call(c),
      onCompleted: () => widget.onCompleted?.call(),
      onError: _failed,
    )..addListener(_refresh);
    unawaited(_session.start());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _retry() {
    if (!_session.failed) return;
    // Keep the position if the failure followed a quality change.
    final resume = _session.resume == null ? null : _session.snapshot?.paused();
    _session.dispose();
    setState(() => _open(retry: true, resume: resume));
  }

  void _failed() {
    final previous = _fallback;
    if (previous != null) {
      _fallback = null;
      final resume = _session.snapshot;
      _session.dispose();
      setState(() {
        _chosen = previous;
        _notice = true;
        _open(resume: resume);
      });
      _noticeTimer?.cancel();
      _noticeTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _notice = false);
      });
      _reportQuality();
    }
    widget.onError?.call();
  }

  void _selectQuality(SmartVideoQuality quality) {
    if (quality.source == _source || !_session.ready) return;
    final resume = _session.snapshot;
    _fallback = _source;
    _session.dispose();
    setState(() {
      _chosen = quality.source;
      _clearNotice();
      _open(resume: resume);
    });
    widget.onQualityChanged?.call(quality);
  }

  void _reportQuality() {
    for (final quality in widget.qualities) {
      if (quality.source == _source) {
        widget.onQualityChanged?.call(quality);
        return;
      }
    }
  }

  void _clearNotice() {
    _noticeTimer?.cancel();
    _notice = false;
  }

  @override
  void didUpdateWidget(SmartVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source && widget.source == _chosen) {
      // The app stored the chosen quality as its source. Already playing.
      _chosen = null;
    } else if (widget.source != oldWidget.source) {
      _chosen = null;
      _fallback = null;
      _clearNotice();
      _session.dispose();
      _open();
      return;
    }
    if (widget.looping != oldWidget.looping) {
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
    _noticeTimer?.cancel();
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
          borderRadius: widget.borderRadius ?? widget.style.borderRadius,
          child: _fullscreen ? const ColoredBox(color: Colors.black) : _stage(),
        ),
      ),
    );
  }

  Widget _stage() {
    final l = widget.labels;
    final session = _session;
    final accent = widget.accentColor ?? widget.style.accent;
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
                color: accent,
                semanticsLabel: l.loading,
                strokeWidth: 3,
              ),
            )
          else ...[
            Align(
              alignment: widget.alignment,
              child: AspectRatio(
                aspectRatio: session.controller.value.aspectRatio,
                child: VideoPlayer(session.controller, key: _videoKey),
              ),
            ),
            PlayerControls(
              key: ObjectKey(session),
              session: session,
              qualities: widget.qualities,
              source: _source,
              onQuality: _selectQuality,
              labels: l,
              style: widget.style,
              accent: accent,
              glass: widget.glass ?? widget.style.glass,
              fullscreen: _fullscreen,
              toggleFullscreen: _toggleFullscreen,
            ),
          ],
          if (_notice)
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  color: Colors.black87,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l.qualityError,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ),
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
