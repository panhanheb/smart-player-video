import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'glass.dart';
import 'labels.dart';
import 'playback.dart';
import 'press_scale.dart';
import 'quality.dart';
import 'seek_feedback.dart';
import 'source.dart';
import 'style.dart';

typedef ThumbnailBuilder = Widget? Function(
  BuildContext context,
  Duration position,
);

class PlayerControls extends StatefulWidget {
  const PlayerControls({
    super.key,
    required this.session,
    required this.qualities,
    required this.source,
    required this.onQuality,
    required this.labels,
    required this.style,
    required this.thumbnailBuilder,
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
  final ThumbnailBuilder? thumbnailBuilder;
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
  // Shown instead of the real position while dragging and until the player
  // has finished seeking there.
  double? _scrub;
  bool _dragging = false;
  final _sliderKey = GlobalKey();
  Rect _sliderRect = Rect.zero;

  // Double tap on the left or right of the video. -1 is the physical left.
  Timer? _tapTimer, _burstTimer;
  int _tapSide = 0, _burstSide = 1, _burstSeconds = 0;
  Duration _burstTarget = Duration.zero;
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
    if (!_playing || _accessible || _menu || _dragging) return;
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _shown = false);
    });
  }

  void _reveal() {
    if (!_shown) setState(() => _shown = true);
    _delayHide();
  }

  void _tapUp(TapUpDetails details) {
    _focus.requestFocus();
    final side = _sideAt(details.localPosition.dx);
    final waiting = _tapTimer?.isActive ?? false;
    _tapTimer?.cancel();
    if (side == 0) {
      _tapSurface();
    } else if ((waiting && side == _tapSide) ||
        (_burstSeconds > 0 && side == _burstSide)) {
      _seekBurst(side);
    } else {
      // Wait for a possible second tap before acting on the first.
      _tapSide = side;
      _tapTimer = Timer(kDoubleTapTimeout, _tapSurface);
    }
  }

  int _sideAt(double x) {
    final width = context.size?.width ?? 0;
    if (width < 210 || _video.value.duration <= Duration.zero) return 0;
    if (x < width * .35) return -1;
    return x > width * .65 ? 1 : 0;
  }

  bool _isForward(int side) =>
      (side > 0) == (Directionality.of(context) == TextDirection.ltr);

  void _seekBurst(int side) {
    if (_burstSeconds == 0) _burstTarget = _video.value.position;
    final end = _video.value.duration;
    final next = _burstTarget + Duration(seconds: _isForward(side) ? 10 : -10);
    _burstTarget = next < Duration.zero
        ? Duration.zero
        : next > end
        ? end
        : next;
    unawaited(session.seek(_burstTarget));
    setState(() {
      _burstSide = side;
      _burstSeconds += 10;
    });
    _burstTimer?.cancel();
    _burstTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _burstSeconds = 0);
    });
  }

  void _tapSurface() {
    if (!mounted) return;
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
    _tapTimer?.cancel();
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
    _tapTimer?.cancel();
    _burstTimer?.cancel();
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
                    onTapUp: _tapUp,
                  ),
                ),
                SeekFeedback(
                  right: _burstSide > 0,
                  forward: _isForward(_burstSide),
                  seconds: _burstSeconds,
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
              child: _hideWhileDragging(
                Row(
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
            ),
            if (!small)
              Align(alignment: Alignment.bottomCenter, child: _bar(v, w, h)),
            if (_dragging) _scrubPreview(w),
          ],
        );
      },
    );
  }

  Widget _hideWhileDragging(Widget child) => AnimatedOpacity(
    opacity: _dragging ? 0 : 1,
    duration: _motion(120),
    child: child,
  );

  Duration _motion(int milliseconds) => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: milliseconds);

  /// Time, and a picture when there is one, above the seek handle.
  Widget _scrubPreview(double w) {
    final total = _video.value.duration.inMilliseconds;
    final scrub = _scrub;
    if (scrub == null || total <= 0) return const SizedBox.shrink();
    final position = Duration(milliseconds: scrub.round());
    final width = w >= 520 ? 160.0 : 120.0;
    final height = width * 9 / 16;
    final roomy = _sliderRect.top > height + 40;
    final picture = roomy
        ? widget.thumbnailBuilder?.call(context, position)
        : null;
    final track = _sliderRect.deflate(12);
    var progress = scrub / total;
    if (Directionality.of(context) == TextDirection.rtl) {
      progress = 1 - progress;
    }
    final center = track.left + track.width * progress;
    return Positioned(
      left: (center - width / 2).clamp(6.0, w - width - 6),
      top: 0,
      width: width,
      height: _sliderRect.top + 4,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (picture != null)
                Container(
                  height: height,
                  clipBehavior: Clip.antiAlias,
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white70, width: 1.2),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 14),
                    ],
                  ),
                  child: SizedBox.expand(child: picture),
                ),
              const SizedBox(height: 4),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xd90e0f11),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    formatTime(position),
                    textDirection: TextDirection.ltr,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.4),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
    return SmartPressScale(
      child: IconButton(
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        iconSize: size,
        color: foreground,
        tooltip: label,
        onPressed: () => _action(onTap),
        icon: Icon(icon, shadows: _shadows(foreground)),
      ),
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
  Color _surface(Color color) {
    // Light surfaces carry dark icons, which need more of the fill to be
    // readable over a dark video.
    final limit = color.computeLuminance() > .4 ? .78 : .42;
    return _blur && color.a > limit ? color.withValues(alpha: limit) : color;
  }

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
      bar = GlassSurface(radius: radius, child: bar);
    }
    return AnimatedPadding(
      duration: _motion(250),
      curve: Curves.easeInOut,
      // Short players have no room to lift the bar below the play button.
      padding: floating
          ? EdgeInsets.fromLTRB(side, 0, side, h >= 200 ? 10 : 1)
          : EdgeInsets.zero,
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
        // Glass draws its own rim.
        border: _blur
            ? null
            : Border.all(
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
          icon: AnimatedSwitcher(
            duration: _motion(180),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: .6, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: Icon(
              icon,
              key: ValueKey(icon),
              shadows: !contrast && (_blur || style.playColor.a < .5)
                  ? _shadows(foreground)
                  : null,
            ),
          ),
        ),
      ),
    );
    if (_blur) {
      button = GlassSurface(radius: radius, child: button);
    }
    return SmartPressScale(
      child: DecoratedBox(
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
    var buffered = time;
    for (final range in v.buffered) {
      final end = range.end.inMilliseconds.toDouble();
      if (range.start.inMilliseconds <= time && end > buffered) buffered = end;
    }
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
                  secondaryActiveTrackColor: widget.accent.withValues(
                    alpha: .32,
                  ),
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
                // Playback reports its position in steps. Glide between them.
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: time),
                  duration: _scrub == null ? _motion(120) : Duration.zero,
                  builder: (context, glide, _) => Slider(
                    key: _sliderKey,
                    value: (_scrub ?? glide).clamp(0, total).toDouble(),
                    secondaryTrackValue: buffered.clamp(0, total).toDouble(),
                    max: total.toDouble(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 18,
                    ),
                    semanticFormatterCallback: (value) =>
                        formatTime(Duration(milliseconds: value.round())),
                    onChangeStart: _dragStart,
                    onChanged: (value) => setState(() => _scrub = value),
                    onChangeEnd: _dragEnd,
                  ),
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

  void _dragStart(double value) {
    _timer?.cancel();
    final slider = _sliderKey.currentContext?.findRenderObject() as RenderBox?;
    final controls = context.findRenderObject() as RenderBox?;
    if (slider != null && controls != null) {
      _sliderRect =
          slider.localToGlobal(Offset.zero, ancestor: controls) & slider.size;
    }
    setState(() {
      _dragging = true;
      _scrub = value;
    });
  }

  Future<void> _dragEnd(double value) async {
    setState(() {
      _dragging = false;
      _scrub = value;
    });
    _delayHide();
    await session.seek(Duration(milliseconds: value.round()));
    // A newer drag keeps its own position.
    if (mounted && !_dragging && _scrub == value) {
      setState(() => _scrub = null);
    }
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
