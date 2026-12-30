import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

import 'demo_state.dart';
import 'tokens.dart';
import 'widgets/header.dart';
import 'widgets/settings_panel.dart';
import 'widgets/theme_gallery.dart';
import 'widgets/url_sheet.dart';
import 'widgets/video_info.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});
  final DemoState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _frames = AssetImage('assets/golden_hour_frames.jpg');

  // Keeps the video running when rotation switches between the two layouts.
  final _playerKey = GlobalKey();
  DemoState get state => widget.state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(_frames, context);
  }

  Future<void> _openUrl() async {
    final links = await showUrlSheet(context, state.strings);
    if (links != null && mounted) state.openLinks(links);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => LayoutBuilder(builder: _layout),
      ),
    ),
  );

  Widget _layout(BuildContext context, BoxConstraints box) {
    final wide = box.maxWidth >= 900;
    const gap = SizedBox(height: AppSpacing.section);
    final header = AppHeader(
      openLabel: state.strings.openUrl,
      onOpen: _openUrl,
    );
    final video = [
      _player(box),
      const SizedBox(height: 18),
      VideoInfo(state: state),
    ];
    final options = [
      ThemeGallery(state: state),
      gap,
      SettingsPanel(state: state),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        wide ? 32 : AppSpacing.screen,
        12,
        wide ? 32 : AppSpacing.screen,
        32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 1240 : 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 18),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: video,
                      ),
                    ),
                    const SizedBox(width: 32),
                    SizedBox(
                      width: 360,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: options,
                      ),
                    ),
                  ],
                )
              else ...[
                ...video,
                gap,
                ...options,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _player(BoxConstraints box) => TweenAnimationBuilder<double>(
    tween: Tween(end: state.position.playerRatio),
    duration: AppMotion.of(context),
    curve: Curves.easeInOut,
    builder: (context, ratio, _) => Center(
      child: ConstrainedBox(
        // Keep the whole player on screen in landscape.
        constraints: BoxConstraints(maxWidth: box.maxHeight * .82 * ratio),
        child: SmartVideoPlayer(
          key: _playerKey,
          source: state.source,
          qualities: state.qualities,
          looping: state.loop,
          style: state.style,
          glass: state.glass,
          alignment: state.position.alignment,
          aspectRatio: ratio,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          thumbnailBuilder: state.isSample ? _frame : null,
          onReady: state.videoReady,
        ),
      ),
    ),
  );

  /// One picture of a 4 × 4 sheet with a frame for every 1.5 seconds.
  Widget _frame(BuildContext context, Duration position) {
    final index = (position.inMilliseconds ~/ 1500).clamp(0, 15);
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: 240,
        height: 135,
        child: ClipRect(
          child: OverflowBox(
            maxWidth: 960,
            maxHeight: 540,
            alignment: Alignment(
              (index % 4) * 2 / 3 - 1,
              (index ~/ 4) * 2 / 3 - 1,
            ),
            child: const Image(image: _frames, width: 960, height: 540),
          ),
        ),
      ),
    );
  }
}
