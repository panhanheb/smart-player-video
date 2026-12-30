import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

/// Blurs whatever is behind [child] and adds the bright rim and soft top
/// reflection of a piece of glass.
class GlassSurface extends StatelessWidget {
  const GlassSurface({super.key, required this.radius, required this.child});

  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: radius,
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: CustomPaint(
        foregroundPainter: _GlassPainter(radius),
        child: child,
      ),
    ),
  );
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter(this.radius);
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      radius.toRRect(rect),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x2effffff), Color(0x00ffffff), Color(0x0fffffff)],
          stops: [0, .5, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      radius.toRRect(rect).deflate(.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xb3ffffff),
            Color(0x26ffffff),
            Color(0x14ffffff),
            Color(0x73ffffff),
          ],
          stops: [0, .35, .65, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.radius != radius;
}
