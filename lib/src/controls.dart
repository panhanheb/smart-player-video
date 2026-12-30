import 'dart:async';
import 'dart:ui' show ImageFilter, FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'labels.dart';
import 'playback.dart';
import 'quality.dart';
import 'source.dart';
import 'style.dart';

class PlayerControls extends StatefulWidget {
  const PlayerControls({
    super.key,
    required this.session,
    required this.qualities,
    required this.source,
    required this.onQuality,
    required this.labels,
    required this.style,
    required this.accent,
    required this.glass,
    required this.fullscreen,
    required this.toggleFullscreen,
  });
  final Playback session;
  final List<SmartVideoQuality> qualities;
  final SmartVideoSource source;
  final ValueChanged<SmartVideoQuality> onQuality;
  final SmartVideoLabels labels;
  final SmartVideoStyle style;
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
  SmartVideoStyle get style => widget.style;
  Playback get session => widget.session;
  bool get _highContrast => MediaQuery.highContrastOf(context);
  bool get _blur =>
      widget.glass &&
      !_highContrast &&
      !MediaQuery.disableAnimationsOf(context);
  Color get _barForeground =>
      _highContrast ? Colors.white : style.toolbarForeground;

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
                          builder: (context, v, _) => _layout(v),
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

  Widget _layout(VideoPlayerValue v) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final small = h < 112 || w < 210;
        final diameter = h >= 260
            ? 72.0
            : h >= 155
            ? 58.0
            : 48.0;
        final play = _playButton(v, diameter);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (!small)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        style.shade.withValues(alpha: 0),
                        style.shade.withValues(alpha: style.shade.a * .09),
                        style.shade,
                      ],
                      stops: const [0, .54, 1],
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
              Align(alignment: Alignment.bottomCenter, child: _bar(v, w, h)),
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
    Color? color,
  }) {
    final foreground =
        color ?? (_highContrast ? Colors.white : style.foreground);
    return IconButton(
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      iconSize: size,
      color: foreground,
      tooltip: label,
      onPressed: () => _action(onTap),
      icon: Icon(icon, shadows: _shadows(foreground)),
    );
  }

  // Dark icons sit on a light surface and need no outline.
  List<Shadow>? _shadows(Color color) => color.computeLuminance() > .4
      ? const [Shadow(color: Colors.black87, blurRadius: 5)]
      : null;

  Widget _fullscreenButton([Color? color]) => _button(
    widget.fullscreen
        ? Icons.fullscreen_exit_rounded
        : Icons.fullscreen_rounded,
    widget.fullscreen ? l.exit : l.enter,
    widget.toggleFullscreen,
    size: 28,
    color: color,
  );

  // Fill colors become translucent only when there is a blur behind them.
  Color _surface(Color color) =>
      _blur && color.a > .47 ? color.withValues(alpha: .47) : color;

  Widget _bar(VideoPlayerValue v, double w, double h) {
    final floating = style.floatingToolbar;
    final side = floating
        ? 8.0
        : w >= 520
        ? 14.0
        : 4.0;
    final color = _highContrast ? Colors.black : _surface(style.toolbarColor);
    final radius = BorderRadius.circular(style.toolbarRadius);
    Widget bar = DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: radius),
      child: Padding(
        padding: floating
            ? EdgeInsets.zero
            : EdgeInsets.fromLTRB(side, 0, side, h >= 260 ? 10 : 1),
        child: SizedBox(
          height: 48,
          child: _toolbar(v, floating ? w - side * 2 : w),
        ),
      ),
    );
    if (_blur && style.toolbarColor.a > 0) {
      bar = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
          child: bar,
        ),
      );
    }
    if (!floating) return bar;
    return Padding(
      // Short players have no room to lift the bar below the play button.
      padding: EdgeInsets.fromLTRB(side, 0, side, h >= 200 ? 10 : 1),
      child: bar,
    );
  }

  Widget _playButton(VideoPlayerValue v, double diameter) {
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
    final contrast = _highContrast;
    final foreground = contrast ? Colors.white : style.playForeground;
    final radius = BorderRadius.circular(diameter / 2 * style.playRoundness);
    final glow = contrast ? null : style.glow;
    Widget button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: contrast ? Colors.black : _surface(style.playColor),
        gradient: contrast ? null : style.playGradient,
        border: Border.all(
          color: contrast ? Colors.white : style.playBorder,
          width: 1.3,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          onPressed: () => _action(session.toggle),
          padding: EdgeInsets.zero,
          color: foreground,
          tooltip: tooltip,
          iconSize: diameter * .58,
          icon: Icon(
            icon,
            shadows: !contrast && style.playColor.a < .5
                ? _shadows(foreground)
                : null,
          ),
        ),
      ),
    );
    if (_blur) {
      button = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
        child: button,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: glow == null
            ? null
            : [BoxShadow(color: glow, blurRadius: 18, spreadRadius: 1)],
      ),
      child: SizedBox.square(
        dimension: diameter,
        child: ClipRRect(borderRadius: radius, child: button),
      ),
    );
  }

  Widget _toolbar(VideoPlayerValue v, double width) {
    final total = v.duration.inMilliseconds;
    final time = (_scrub ?? v.position.inMilliseconds.toDouble())
        .clamp(0.0, total > 0 ? total.toDouble() : 0.0)
        .toDouble();
    final elapsed = formatTime(Duration(milliseconds: time.round()));
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final qualityWidth = widget.qualities.length > 1 ? 54 : 0;
    final showBoth =
        width >=
        258 + qualityWidth + (v.duration.inHours > 0 ? 136 : 85) * scale;
    final showTime =
        width >=
        250 + qualityWidth + (v.duration.inHours > 0 ? 70 : 42) * scale;
    final muted = v.volume == 0;
    return Row(
      children: [
        _button(
          muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          muted ? l.unmute : l.mute,
          session.mute,
          color: _barForeground,
        ),
        if (total > 0 && showTime)
          Flexible(
            flex: 0,
            child: Text(
              showBoth ? '$elapsed  /  ${formatTime(v.duration)}' : elapsed,
              maxLines: 1,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 13,
                color: _barForeground,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        if (total > 0)
          Expanded(
            child: Semantics(
              label: l.seek,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: style.trackHeight,
                  trackShape: style.squareTrack
                      ? const RectangularSliderTrackShape()
                      : const RoundedRectSliderTrackShape(),
                  activeTrackColor: widget.accent,
                  thumbColor: widget.accent,
                  inactiveTrackColor: _highContrast
                      ? Colors.white38
                      : style.trackColor,
                  thumbShape: style.thumbRadius == 0
                      ? SliderComponentShape.noThumb
                      : RoundSliderThumbShape(
                          enabledThumbRadius: style.thumbRadius,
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
        if (qualityWidth > 0 && width >= 289) _qualityMenu(scale),
        if (width >= 235) _speedMenu(v.playbackSpeed, scale),
        _fullscreenButton(_barForeground),
      ],
    );
  }

  Widget _speedMenu(double speed, double scale) {
    String label(double value) =>
        '${value.toString().replaceFirst(RegExp(r'\.0$'), '')}×';
    return _menuButton<double>(
      tooltip: l.speed,
      text: label(speed),
      icon: Icons.speed_rounded,
      scale: scale,
      selected: speed,
      options: {
        for (final rate in const [.5, .75, 1.0, 1.25, 1.5, 1.75, 2.0])
          rate: label(rate),
      },
      onSelected: (rate) =>
          unawaited(session.run((c) => c.setPlaybackSpeed(rate))),
    );
  }

  Widget _qualityMenu(double scale) {
    SmartVideoQuality? current;
    for (final quality in widget.qualities) {
      if (quality.source == widget.source) {
        current = quality;
        break;
      }
    }
    return _menuButton<SmartVideoQuality>(
      tooltip: l.quality,
      text: current?.label,
      icon: Icons.high_quality_rounded,
      scale: scale,
      selected: current,
      options: {for (final q in widget.qualities) q: q.label},
      onSelected: widget.onQuality,
    );
  }

  Widget _menuButton<T>({
    required String tooltip,
    required String? text,
    required IconData icon,
    required double scale,
    required T? selected,
    required Map<T, String> options,
    required ValueChanged<T> onSelected,
  }) {
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: selected,
      position: PopupMenuPosition.under,
      onOpened: () {
        _menu = true;
        _timer?.cancel();
      },
      onCanceled: _menuClosed,
      onSelected: (value) {
        if (!mounted) return;
        _menuClosed();
        onSelected(value);
      },
      itemBuilder: (context) => [
        for (final option in options.entries)
          CheckedPopupMenuItem<T>(
            value: option.key,
            checked: option.key == selected,
            child: Text(option.value),
          ),
      ],
      child: SizedBox(
        width: 54,
        height: 48,
        child: Center(
          child: text == null || scale > 1.2
              ? Icon(icon, color: _barForeground)
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: TextStyle(
                      color: _barForeground,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
