import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

import '../demo_state.dart';
import '../tokens.dart';

class VideoInfo extends StatelessWidget {
  const VideoInfo({super.key, required this.state});
  final DemoState state;

  @override
  Widget build(BuildContext context) {
    final s = state.strings;
    final media = state.media;
    final facts = [
      state.isSample ? s.localAsset : s.networkVideo,
      ?media.format,
      ?MediaInfo.resolution(state.videoSize),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    media.title.isEmpty ? s.networkVideo : media.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headline,
                  ),
                  const SizedBox(height: 4),
                  Text(facts.join('  ·  '), style: AppText.body),
                ],
              ),
            ),
            const SizedBox(width: 12),
            LoopToggle(
              label: s.loop,
              value: state.loop,
              onChanged: state.setLoop,
            ),
          ],
        ),
        if (!state.isSample)
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: state.openSample,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(s.backToSample),
          ),
      ],
    );
  }
}

/// Pill that lights up and spins its icon once when it changes.
class LoopToggle extends StatelessWidget {
  const LoopToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context);
    final color = value ? AppColors.accent : AppColors.textSecondary;
    // Leave room for the title on small screens and with very large text.
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 24;
    return Semantics(
      button: true,
      toggled: value,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: SmartPressScale(
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeInOut,
          decoration: ShapeDecoration(
            color: value ? AppColors.accentSurface : AppColors.surface,
            shape: StadiumBorder(
              side: BorderSide(
                color: value ? AppColors.accent : AppColors.divider,
              ),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onChanged(!value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedRotation(
                        turns: value ? .5 : 0,
                        duration: duration,
                        curve: Curves.easeInOut,
                        child: Icon(
                          Icons.repeat_rounded,
                          size: 20,
                          color: color,
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 8),
                        AnimatedDefaultTextStyle(
                          duration: duration,
                          style: AppText.label.copyWith(
                            color: value ? AppColors.accent : AppColors.text,
                          ),
                          child: Text(label),
                        ),
                      ],
                    ],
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
