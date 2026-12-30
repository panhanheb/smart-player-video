import 'dart:async';
import 'dart:ui' show ImageFilter, FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'labels.dart';
import 'playback.dart';

class PlayerControls extends StatefulWidget {
  const PlayerControls({
    super.key,
    required this.session,
    required this.labels,
    required this.accent,
    required this.glass,
    required this.fullscreen,
    required this.toggleFullscreen,
  });
  final Playback session;
  final SmartVideoLabels labels;
  final Color accent;
  final bool glass;
  final bool fullscreen;
  final VoidCallback toggleFullscreen;

  @override
  State<PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<PlayerControls> {
  final _focus = FocusNode(debugLabel: 'Video controls');
  late final VideoPlayerController _video;
  Timer? _timer;
  bool _shown = true, _menu = false, _accessible = false, _playing = false;
  double? _scrub;
  SmartVideoLabels get l => widget.labels;
  Playback get session => widget.session;

  @override
  void initState() {
    super.initState();
    _video = session.controller..addListener(_playState);
    _playing = _video.value.isPlaying;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _accessible = MediaQuery.accessibleNavigationOf(context);
    if (_accessible) _shown = true;
    _delayHide();
  }

  void _playState() {
    final current = _video.value.isPlaying;
    if (_playing == current) return;
    _playing = current;
    _reveal();
  }

  void _delayHide() {
    _timer?.cancel();
    if (!_playing || _accessible || _menu || _scrub != null) return;
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _shown = false);
    });
  }

  void _reveal() {
    if (!_shown) setState(() => _shown = true);
    _delayHide();
  }

  void _tapSurface() {
    _focus.requestFocus();
    if (!_playing) {
      session.toggle();
    } else if (_shown && !_accessible) {
      _timer?.cancel();
      setState(() => _shown = false);
    } else {
      _reveal();
    }
  }

  void _action(VoidCallback command) {
    _reveal();
    command();
  }

  void _menuClosed() {
    if (!mounted) return;
    _menu = false;
    _reveal();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _video.removeListener(_playState);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () =>
            _action(session.toggle),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _action(() => session.skip(-10)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _action(() => session.skip(10)),
        const SingleActivator(LogicalKeyboardKey.keyM): () =>
            _action(session.mute),
        const SingleActivator(LogicalKeyboardKey.keyF): widget.toggleFullscreen,
      },
      child: Focus(
        focusNode: _focus,
        autofocus: widget.fullscreen,
        onFocusChange: (focused) {
          if (focused) _reveal();
        },
        child: MouseRegion(
          onHover: (_) => _reveal(),
          child: Listener(
            onPointerDown: (_) => _timer?.cancel(),
            onPointerUp: (_) => _delayHide(),
            onPointerCancel: (_) => _delayHide(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  label: _shown ? null : l.controls,
                  onTap: _shown ? null : _reveal,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: _tapSurface,
                  ),
                ),
                IgnorePointer(
                  ignoring: !_shown,
                  child: ExcludeFocus(
                    excluding: !_shown,
                    child: ExcludeSemantics(
                      excluding: !_shown,
                      child: AnimatedOpacity(
                        opacity: _shown ? 1 : 0,
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        child: ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: _video,
                          builder: (context, v, _) =>
                              _layout(v, highContrast, reduce),
                        ),
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: _video,
                    builder: (context, v, _) => v.isBuffering && v.isPlaying
                        ? Align(
                            alignment: Alignment.topCenter,
                            child: LinearProgressIndicator(
                              semanticsLabel: l.buffering,
                              color: widget.accent,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _layout(VideoPlayerValue v, bool highContrast, bool reduce) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final small = h < 112 || w < 210;
        final diameter = h >= 260
            ? 72.0
            : h >= 155
            ? 58.0
            : 48.0;
        final play = _playButton(v, diameter, highContrast, reduce);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (!small)
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0x14000000),
                        Color(0xd9000000),
                      ],
                      stops: [0, .54, 1],
                    ),
                  ),
                ),
              ),
            Align(
              alignment: small
                  ? Alignment.center
                  : Alignment(0, h < 200 ? -.31 : -.06),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!small && v.duration > Duration.zero) ...[
                    _button(
                      Icons.replay_10_rounded,
                      l.back,
                      () => session.skip(-10),
                      size: 28,
                    ),
                    SizedBox(width: w >= 520 ? 24 : 10),
                  ],
                  play,
                  if (!small && v.duration > Duration.zero) ...[
                    SizedBox(width: w >= 520 ? 24 : 10),
                    _button(
                      Icons.forward_10_rounded,
                      l.forward,
                      () => session.skip(10),
                      size: 28,
                    ),
                  ],
                  if (small && w >= 112) _fullscreenButton(),
                ],
              ),
            ),
            if (!small)
              Align(
                alignment: Alignment.bottomCenter,
                child: ColoredBox(
                  color: highContrast ? Colors.black : Colors.transparent,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      w >= 520 ? 14 : 4,
                      0,
                      w >= 520 ? 14 : 4,
                      h >= 260 ? 10 : 1,
                    ),
                    child: SizedBox(height: 48, child: _toolbar(v, w)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _button(
    IconData icon,
    String label,
    VoidCallback onTap, {
    double size = 23,
  }) {
    return IconButton(
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      iconSize: size,
      color: Colors.white,
      tooltip: label,
      onPressed: () => _action(onTap),
      icon: Icon(
        icon,
        shadows: const [Shadow(color: Colors.black87, blurRadius: 5)],
      ),
    );
  }

  Widget _fullscreenButton() => _button(
    widget.fullscreen
        ? Icons.fullscreen_exit_rounded
        : Icons.fullscreen_rounded,
    widget.fullscreen ? l.exit : l.enter,
    widget.toggleFullscreen,
    size: 28,
  );

  Widget _playButton(
    VideoPlayerValue v,
    double diameter,
    bool highContrast,
    bool reduce,
  ) {
    final icon = v.isPlaying
        ? Icons.pause_rounded
        : v.isCompleted
        ? Icons.replay_rounded
        : Icons.play_arrow_rounded;
    final tooltip = v.isPlaying
        ? l.pause
        : v.isCompleted
        ? l.replay
        : l.play;
    final blur = widget.glass && !highContrast && !reduce;
    Widget circle = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highContrast
            ? Colors.black
            : blur
            ? const Color(0x77202a33)
            : const Color(0xe81d222a),
        border: Border.all(
          color: highContrast ? Colors.white : Colors.white54,
          width: 1.3,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          onPressed: () => _action(session.toggle),
          padding: EdgeInsets.zero,
          color: Colors.white,
          tooltip: tooltip,
          iconSize: diameter * .58,
          icon: Icon(icon),
        ),
      ),
    );
    if (blur) {
      circle = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
        child: circle,
      );
    }
    return SizedBox.square(
      dimension: diameter,
      child: ClipOval(child: circle),
    );
  }

  Widget _toolbar(VideoPlayerValue v, double width) {
    final total = v.duration.inMilliseconds;
    final time = (_scrub ?? v.position.inMilliseconds.toDouble())
        .clamp(0.0, total > 0 ? total.toDouble() : 0.0)
        .toDouble();
    final elapsed = formatTime(Duration(milliseconds: time.round()));
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final showBoth = width >= 258 + (v.duration.inHours > 0 ? 136 : 85) * scale;
    final showTime = width >= 250 + (v.duration.inHours > 0 ? 70 : 42) * scale;
    final muted = v.volume == 0;
    return Row(
      children: [
        _button(
          muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          muted ? l.unmute : l.mute,
          session.mute,
        ),
        if (total > 0 && showTime)
          Flexible(
            flex: 0,
            child: Text(
              showBoth ? '$elapsed  /  ${formatTime(v.duration)}' : elapsed,
              maxLines: 1,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        if (total > 0)
          Expanded(
            child: Semantics(
              label: l.seek,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: widget.accent,
                  thumbColor: widget.accent,
                  inactiveTrackColor: Colors.white38,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                ),
                child: Slider(
                  value: time,
                  max: total.toDouble(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 18,
                  ),
                  semanticFormatterCallback: (value) =>
                      formatTime(Duration(milliseconds: value.round())),
                  onChangeStart: (value) {
                    _timer?.cancel();
                    _scrub = value;
                  },
                  onChanged: (value) => setState(() => _scrub = value),
                  onChangeEnd: (value) {
                    setState(() => _scrub = null);
                    session.seek(Duration(milliseconds: value.round()));
                    _delayHide();
                  },
                ),
              ),
            ),
          )
        else
          const Spacer(),
        if (width >= 235) _speedMenu(v.playbackSpeed, scale),
        _fullscreenButton(),
      ],
    );
  }

  Widget _speedMenu(double speed, double scale) {
    String label(double value) =>
        '${value.toString().replaceFirst(RegExp(r'\.0$'), '')}×';
    return PopupMenuButton<double>(
      tooltip: l.speed,
      initialValue: speed,
      position: PopupMenuPosition.under,
      onOpened: () {
        _menu = true;
        _timer?.cancel();
      },
      onCanceled: _menuClosed,
      onSelected: (rate) {
        if (!mounted) return;
        _menuClosed();
        unawaited(session.run((c) => c.setPlaybackSpeed(rate)));
      },
      itemBuilder: (context) => [
        for (final rate in const [.5, .75, 1.0, 1.25, 1.5, 1.75, 2.0])
          CheckedPopupMenuItem<double>(
            value: rate,
            checked: rate == speed,
            child: Text(label(rate)),
          ),
      ],
      child: SizedBox(
        width: 54,
        height: 48,
        child: Center(
          child: scale > 1.2
              ? const Icon(Icons.speed_rounded, color: Colors.white)
              : Text(
                  label(speed),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
        ),
      ),
    );
  }
}
