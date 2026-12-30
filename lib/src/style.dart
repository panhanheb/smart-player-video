import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

/// Look of the player controls. Pick a preset, or create your own.
///
/// High contrast mode replaces the button and toolbar colors with black and
/// white, whichever style is selected.
@immutable
class SmartVideoStyle {
  const SmartVideoStyle({
    required this.name,
    this.accent = const Color(0xffc0fa72),
    this.foreground = const Color(0xffffffff),
    this.playColor = const Color(0xe81d222a),
    this.playGradient,
    this.playForeground = const Color(0xffffffff),
    this.playBorder = const Color(0x8affffff),
    this.playRoundness = 1,
    this.glow,
    this.glass = false,
    this.toolbarColor = const Color(0x00000000),
    this.toolbarForeground = const Color(0xffffffff),
    this.toolbarRadius = 0,
    this.floatingToolbar = false,
    this.trackColor = const Color(0x62ffffff),
    this.trackHeight = 4,
    this.squareTrack = false,
    this.thumbRadius = 6,
    this.shade = const Color(0xd9000000),
    this.borderRadius = BorderRadius.zero,
  }) : assert(playRoundness >= 0 && playRoundness <= 1),
       assert(trackHeight > 0),
       assert(thumbRadius >= 0);

  /// Short display name, for example for a style picker.
  final String name;

  /// Played part of the seek bar and the loading indicators.
  final Color accent;

  /// Skip buttons beside the play button.
  final Color foreground;

  /// Play button fill. Made more transparent while [glass] blur is active.
  final Color playColor;

  /// Optional gradient painted instead of [playColor].
  final Gradient? playGradient;
  final Color playForeground;
  final Color playBorder;

  /// Play button corners, from 0 (square) to 1 (circle).
  final double playRoundness;

  /// Optional colored light around the play button.
  final Color? glow;

  /// Blur the video behind the play button and a colored toolbar.
  final bool glass;

  /// Toolbar background. Transparent by default.
  final Color toolbarColor;
  final Color toolbarForeground;
  final double toolbarRadius;

  /// Inset the toolbar from the edges of the player.
  final bool floatingToolbar;

  /// Remaining part of the seek bar.
  final Color trackColor;
  final double trackHeight;
  final bool squareTrack;

  /// Seek handle size. Zero hides the handle; the bar can still be dragged.
  final double thumbRadius;

  /// Darkest color of the gradient behind the controls.
  final Color shade;

  /// Clipping radius while inline.
  final BorderRadius borderRadius;

  /// Dark round button and lime seek bar. The default.
  static const classic = SmartVideoStyle(name: 'Classic');

  /// Blurred button and floating pill toolbar.
  static const frosted = SmartVideoStyle(
    name: 'Frosted',
    accent: Color(0xffffffff),
    playColor: Color(0xe84a5866),
    toolbarColor: Color(0xe84a5866),
    toolbarRadius: 24,
    floatingToolbar: true,
    glass: true,
    shade: Color(0x66000000),
    borderRadius: BorderRadius.all(Radius.circular(24)),
  );

  /// Bare icons and a thin seek bar without a handle.
  static const minimal = SmartVideoStyle(
    name: 'Minimal',
    accent: Color(0xffffffff),
    playColor: Color(0x00000000),
    playBorder: Color(0x00000000),
    trackHeight: 2,
    thumbRadius: 0,
  );

  /// Movie-theater red on deep black.
  static const cinema = SmartVideoStyle(
    name: 'Cinema',
    accent: Color(0xffe50914),
    playColor: Color(0xffe50914),
    playBorder: Color(0x00000000),
    playRoundness: .3,
    trackHeight: 5,
    thumbRadius: 8,
    shade: Color(0xf2000000),
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );

  /// Glowing cyan outline with pink controls.
  static const neon = SmartVideoStyle(
    name: 'Neon',
    accent: Color(0xffff4fd8),
    foreground: Color(0xff3df5ff),
    playColor: Color(0xff120a2a),
    playForeground: Color(0xff3df5ff),
    playBorder: Color(0xff3df5ff),
    glow: Color(0xff3df5ff),
    toolbarColor: Color(0xcc120a2a),
    toolbarForeground: Color(0xff3df5ff),
    trackColor: Color(0x553df5ff),
    trackHeight: 3,
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );

  /// White floating toolbar with dark icons.
  static const light = SmartVideoStyle(
    name: 'Light',
    accent: Color(0xff2f6bff),
    playColor: Color(0xf5ffffff),
    playForeground: Color(0xff16181d),
    playBorder: Color(0x00000000),
    toolbarColor: Color(0xf5ffffff),
    toolbarForeground: Color(0xff16181d),
    toolbarRadius: 14,
    floatingToolbar: true,
    trackColor: Color(0x3316181d),
    shade: Color(0x40000000),
    borderRadius: BorderRadius.all(Radius.circular(18)),
  );

  /// Deep blue toolbar with an aqua gradient button.
  static const ocean = SmartVideoStyle(
    name: 'Ocean',
    accent: Color(0xff4fd1ff),
    playGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xff0a8fc7), Color(0xff0b4fa8)],
    ),
    playBorder: Color(0xff8fe3ff),
    toolbarColor: Color(0xd9062a4f),
    trackColor: Color(0x558fe3ff),
    shade: Color(0xcc04182e),
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );

  /// Warm orange to magenta gradient.
  static const sunset = SmartVideoStyle(
    name: 'Sunset',
    accent: Color(0xffffa24c),
    playGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xffe8591c), Color(0xffc2186b)],
    ),
    playBorder: Color(0x00000000),
    playRoundness: .6,
    trackHeight: 6,
    thumbRadius: 9,
    shade: Color(0xe63b0a2a),
    borderRadius: BorderRadius.all(Radius.circular(20)),
  );

  /// Black and gold with fine lines.
  static const gold = SmartVideoStyle(
    name: 'Gold',
    accent: Color(0xffe3b953),
    foreground: Color(0xfff3dfae),
    playColor: Color(0xf0100e0a),
    playForeground: Color(0xffe3b953),
    playBorder: Color(0xffe3b953),
    toolbarForeground: Color(0xfff3dfae),
    trackColor: Color(0x55e3b953),
    trackHeight: 2,
    thumbRadius: 5,
    shade: Color(0xf0100e0a),
  );

  /// Square cassette-player buttons and a chunky seek bar.
  static const retro = SmartVideoStyle(
    name: 'Retro',
    accent: Color(0xffd9480f),
    foreground: Color(0xfff6e7c8),
    playColor: Color(0xfff6e7c8),
    playForeground: Color(0xff3a2a1a),
    playBorder: Color(0xff3a2a1a),
    playRoundness: 0,
    toolbarColor: Color(0xfff6e7c8),
    toolbarForeground: Color(0xff3a2a1a),
    trackColor: Color(0x553a2a1a),
    trackHeight: 10,
    squareTrack: true,
    thumbRadius: 0,
    shade: Color(0x66000000),
  );

  /// Soft pink with a thick rounded seek bar.
  static const candy = SmartVideoStyle(
    name: 'Candy',
    accent: Color(0xffff6fae),
    playColor: Color(0xffffd3e6),
    playForeground: Color(0xffa3195b),
    playBorder: Color(0xffffffff),
    playRoundness: .7,
    toolbarColor: Color(0xf0a3195b),
    toolbarRadius: 24,
    floatingToolbar: true,
    trackHeight: 10,
    thumbRadius: 9,
    shade: Color(0x4d000000),
    borderRadius: BorderRadius.all(Radius.circular(28)),
  );

  /// Blend of two styles, used for animated style changes.
  static SmartVideoStyle lerp(SmartVideoStyle a, SmartVideoStyle b, double t) {
    if (t <= 0 || identical(a, b)) return a;
    if (t >= 1) return b;
    Color color(Color from, Color to) => Color.lerp(from, to, t)!;
    double number(double from, double to) => lerpDouble(from, to, t)!;
    // A plain fill is treated as a gradient of one color.
    Gradient fill(SmartVideoStyle s) =>
        s.playGradient ?? LinearGradient(colors: [s.playColor, s.playColor]);
    return SmartVideoStyle(
      name: b.name,
      accent: color(a.accent, b.accent),
      foreground: color(a.foreground, b.foreground),
      playColor: color(a.playColor, b.playColor),
      playGradient: a.playGradient == null && b.playGradient == null
          ? null
          : Gradient.lerp(fill(a), fill(b), t),
      playForeground: color(a.playForeground, b.playForeground),
      playBorder: color(a.playBorder, b.playBorder),
      playRoundness: number(a.playRoundness, b.playRoundness),
      glow: Color.lerp(a.glow, b.glow, t),
      glass: b.glass,
      toolbarColor: color(a.toolbarColor, b.toolbarColor),
      toolbarForeground: color(a.toolbarForeground, b.toolbarForeground),
      toolbarRadius: number(a.toolbarRadius, b.toolbarRadius),
      floatingToolbar: b.floatingToolbar,
      trackColor: color(a.trackColor, b.trackColor),
      trackHeight: number(a.trackHeight, b.trackHeight),
      squareTrack: b.squareTrack,
      thumbRadius: number(a.thumbRadius, b.thumbRadius),
      shade: color(a.shade, b.shade),
      borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
    );
  }

  /// Every preset, starting with the default.
  static const values = [
    classic,
    frosted,
    minimal,
    cinema,
    neon,
    light,
    ocean,
    sunset,
    gold,
    retro,
    candy,
  ];
}
