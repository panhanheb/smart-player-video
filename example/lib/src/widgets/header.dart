import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

import '../tokens.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.openLabel, required this.onOpen});
  final String openLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.text,
      side: const BorderSide(color: AppColors.divider),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: AppText.label,
    );
    const icon = Icon(Icons.link_rounded, size: 20, color: AppColors.accent);
    return LayoutBuilder(
      builder: (context, box) {
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
        return Row(
          children: [
            const ExcludeSemantics(child: PlayLogo()),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Video Player Smart',
                  style: AppText.brand.copyWith(letterSpacing: -.4),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SmartPressScale(
              child: largeText || box.maxWidth < 330
                  ? IconButton.filled(
                      tooltip: openLabel,
                      style: style,
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: onOpen,
                      icon: icon,
                    )
                  : FilledButton.icon(
                      style: style,
                      onPressed: onOpen,
                      icon: icon,
                      label: Text(openLabel),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Two overlapping rounded play triangles.
class PlayLogo extends StatelessWidget {
  const PlayLogo({super.key, this.size = 34});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 34;
    void triangle(double left, Color color) {
      final path = Path()
        ..moveTo((left + 3) * u, 7 * u)
        ..lineTo((left + 20) * u, 17 * u)
        ..lineTo((left + 3) * u, 27 * u)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = color)
        // A round stroke softens the corners.
        ..drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * u
            ..strokeJoin = StrokeJoin.round,
        );
    }

    triangle(0, const Color(0xff5f8038));
    triangle(9, AppColors.accent);
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}
