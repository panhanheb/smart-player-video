import 'package:material_ui/material_ui.dart';

/// Brief highlight on one side of the video after a double tap.
class SeekFeedback extends StatelessWidget {
  const SeekFeedback({
    super.key,
    required this.right,
    required this.forward,
    required this.seconds,
  });

  /// Physical side of the player.
  final bool right;
  final bool forward;

  /// Total distance of the current series of taps. Zero hides the highlight.
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    const curve = Radius.elliptical(90, 200);
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: seconds == 0 ? 0 : 1,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
        child: Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: .36,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x3dffffff),
                borderRadius: right
                    ? const BorderRadius.horizontal(left: curve)
                    : const BorderRadius.horizontal(right: curve),
              ),
              child: Center(
                child: TweenAnimationBuilder<double>(
                  // A new key replays the pulse for every extra tap.
                  key: ValueKey(seconds),
                  tween: Tween(begin: reduce ? 1 : .7, end: 1),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          forward
                              ? Icons.fast_forward_rounded
                              : Icons.fast_rewind_rounded,
                          textDirection: TextDirection.ltr,
                          color: Colors.white,
                          size: 34,
                        ),
                        Text(
                          seconds == 0 ? '' : '${forward ? '+' : '−'}$seconds',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
