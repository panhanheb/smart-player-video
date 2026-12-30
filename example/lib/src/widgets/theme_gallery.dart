import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

import '../demo_state.dart';
import '../tokens.dart';
import 'app_sheet.dart';

/// Three themes with a button for the rest.
class ThemeGallery extends StatelessWidget {
  const ThemeGallery({super.key, required this.state});
  final DemoState state;

  /// The usual three. A theme picked elsewhere takes the last place, so the
  /// current one is always visible.
  static List<SmartVideoStyle> featured(SmartVideoStyle selected) {
    const usual = [
      SmartVideoStyle.classic,
      SmartVideoStyle.frosted,
      SmartVideoStyle.cinema,
    ];
    return usual.contains(selected) ? usual : [...usual.take(2), selected];
  }

  @override
  Widget build(BuildContext context) {
    final s = state.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(s.playerThemes, style: AppText.section),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.only(left: 12),
              ),
              onPressed: () => showAppSheet<void>(
                context,
                builder: (_) => _GallerySheet(state: state),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.viewAll.replaceFirst(
                      '{n}',
                      '${SmartVideoStyle.values.length}',
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, style) in featured(state.style).indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: ThemeCard(
                  style: style,
                  selected: style == state.style,
                  onTap: () => state.selectStyle(style),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _GallerySheet extends StatelessWidget {
  const _GallerySheet({required this.state});
  final DemoState state;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final s = state.strings;
      return ConstrainedBox(
        // Leaves the player visible, so a choice can be seen immediately.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .58,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetTitle(
              s.playerThemes,
              trailing: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.done),
              ),
            ),
            Flexible(
              child: LayoutBuilder(
                builder: (context, box) {
                  final columns = box.maxWidth < 340
                      ? 2
                      : box.maxWidth < 560
                      ? 3
                      : 4;
                  final width =
                      (box.maxWidth - 40 - 12 * (columns - 1)) / columns;
                  final text = MediaQuery.textScalerOf(context).scale(13) * 1.5;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 14,
                      mainAxisExtent:
                          width / ThemeCard.previewRatio + 10 + text,
                    ),
                    itemCount: SmartVideoStyle.values.length,
                    itemBuilder: (context, i) {
                      final style = SmartVideoStyle.values[i];
                      return ThemeCard(
                        style: style,
                        selected: style == state.style,
                        onTap: () => state.selectStyle(style),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Miniature player drawn from the colors and shapes of a theme.
class ThemeCard extends StatelessWidget {
  const ThemeCard({
    super.key,
    required this.style,
    required this.selected,
    required this.onTap,
  });
  final SmartVideoStyle style;
  final bool selected;
  final VoidCallback onTap;

  static const previewRatio = 1.3;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context);
    const outer = AppSpacing.radiusSmall;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: style.name,
      excludeSemantics: true,
      onTap: onTap,
      child: SmartPressScale(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: previewRatio,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeInOut,
                padding: EdgeInsets.all(selected ? 4 : 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(outer),
                  border: Border.all(
                    width: 2,
                    color: selected ? AppColors.accent : AppColors.divider,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(outer - 5),
                      child: _Preview(style),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: AnimatedScale(
                        scale: selected ? 1 : 0,
                        duration: duration,
                        curve: selected ? Curves.easeOutBack : Curves.easeInOut,
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: CircleAvatar(
                            radius: 10,
                            backgroundColor: AppColors.accent,
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: AppColors.background,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(outer - 5),
                        onTap: onTap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: AppText.label.copyWith(
                color: selected ? AppColors.accent : AppColors.textSecondary,
              ),
              child: Text(
                style.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.style);
  final SmartVideoStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final u = box.maxWidth / 100;
      final glass = style.glass || style == SmartVideoStyle.classic;
      Color surface(Color color) =>
          glass && color.a > .5 ? color.withValues(alpha: .5) : color;
      final inset = style.floatingToolbar ? 5 * u : 0.0;
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/golden_hour_poster.jpg', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [style.shade.withValues(alpha: 0), style.shade],
                stops: const [.35, 1],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, -.2),
            child: Container(
              width: 30 * u,
              height: 30 * u,
              decoration: BoxDecoration(
                color: surface(style.playColor),
                gradient: style.playGradient,
                borderRadius: BorderRadius.circular(
                  15 * u * style.playRoundness,
                ),
                border: Border.all(color: style.playBorder),
                boxShadow: style.glow == null
                    ? null
                    : [BoxShadow(color: style.glow!, blurRadius: 9 * u)],
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                size: 20 * u,
                color: style.playForeground,
              ),
            ),
          ),
          Positioned(
            left: inset,
            right: inset,
            bottom: inset,
            height: 16 * u,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surface(style.toolbarColor),
                borderRadius: BorderRadius.circular(
                  style.toolbarRadius.clamp(0, 8 * u).toDouble(),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8 * u),
                child: Center(child: _track(u)),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _track(double u) {
    final height = (style.trackHeight * .7).clamp(1.5, 6).toDouble();
    final thumb = style.thumbRadius * 1.3;
    return SizedBox(
      height: 10 * u,
      child: Row(
        children: [
          Expanded(flex: 45, child: _line(style.accent, height)),
          if (thumb > 0)
            Container(
              width: thumb,
              height: thumb,
              decoration: BoxDecoration(
                color: style.accent,
                shape: BoxShape.circle,
              ),
            ),
          Expanded(flex: 55, child: _line(style.trackColor, height)),
        ],
      ),
    );
  }

  Widget _line(Color color, double height) => Center(
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(style.squareTrack ? 0 : height),
      ),
    ),
  );
}
