import 'package:flutter/widgets.dart';

/// Shrinks its child slightly while pressed. Does not handle taps itself, so
/// it can wrap any button. Does nothing when reduced motion is requested.
class SmartPressScale extends StatefulWidget {
  const SmartPressScale({super.key, required this.child, this.scale = .96});

  final Widget child;

  /// Size while pressed.
  final double scale;

  @override
  State<SmartPressScale> createState() => _SmartPressScaleState();
}

class _SmartPressScaleState extends State<SmartPressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed && !reduce ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
