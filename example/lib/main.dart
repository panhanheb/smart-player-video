import 'package:material_ui/material_ui.dart';
import 'package:video_player_smart/video_player_smart.dart';

const _accent = Color(0xffc6fc72);
const _bg = Color(0xff101214);
const _muted = Color(0xffa3a8b0);
const _sample = SmartVideoSource.asset('assets/golden_hour.mp4');

void main() => runApp(const PlayerDemo());

class PlayerDemo extends StatelessWidget {
  const PlayerDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Video Player Smart',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.dark,
        ).copyWith(primary: _accent, onPrimary: _bg),
      ),
      home: const _Home(),
    );
  }
}

class _Home extends StatefulWidget {
  const _Home();
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  SmartVideoSource _source = _sample;
  bool _loop = false, _glass = true, _khmer = false;

  Future<void> _openUrl() async {
    final url = await showDialog<String>(
      context: context,
      builder: (_) => const _UrlDialog(),
    );
    if (url != null && mounted) {
      setState(() => _source = SmartVideoSource.network(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sample = _source == _sample;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 984),
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxWidth < 680;
                final scaled = MediaQuery.textScalerOf(context).scale(16) > 20;
                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _toggle(
                      Icons.repeat_rounded,
                      'Loop',
                      _loop,
                      (v) => setState(() => _loop = v),
                    ),
                    _toggle(
                      Icons.blur_on_rounded,
                      'Glass',
                      _glass,
                      (v) => setState(() => _glass = v),
                    ),
                    _toggle(
                      Icons.translate_rounded,
                      'Khmer',
                      _khmer,
                      (v) => setState(() => _khmer = v),
                    ),
                  ],
                );
                final title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sample ? 'Golden Hour' : 'Network video',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 23 : 28,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (sample)
                      const Text(
                        'Local asset   ·   MP4   ·   720p',
                        style: TextStyle(color: _muted, fontSize: 14),
                      )
                    else
                      TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => setState(() => _source = _sample),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Back to sample'),
                      ),
                  ],
                );
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 16 : 32,
                    compact ? 20 : 32,
                    compact ? 16 : 32,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const _Mark(),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Video Player Smart',
                              style: TextStyle(
                                fontSize: compact ? 17 : 21,
                                letterSpacing: -.5,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (scaled || box.maxWidth < 360)
                            IconButton.filled(
                              tooltip: 'Open URL',
                              onPressed: _openUrl,
                              icon: const Icon(Icons.link_rounded),
                            )
                          else
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 17,
                                ),
                                minimumSize: const Size(0, 42),
                              ),
                              onPressed: _openUrl,
                              icon: const Icon(Icons.link_rounded, size: 21),
                              label: const Text(
                                'Open URL',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: compact ? 22 : 28),
                      SmartVideoPlayer(
                        source: _source,
                        looping: _loop,
                        glass: _glass,
                        labels: _khmer
                            ? SmartVideoLabels.khmer
                            : const SmartVideoLabels(),
                        borderRadius: BorderRadius.circular(compact ? 16 : 22),
                        aspectRatio: 16 / 9,
                      ),
                      SizedBox(height: compact ? 18 : 24),
                      if (compact || scaled) ...[
                        title,
                        const SizedBox(height: 16),
                        actions,
                      ] else
                        Row(
                          children: [
                            Expanded(child: title),
                            actions,
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggle(
    IconData icon,
    String label,
    bool value,
    ValueChanged<bool> change,
  ) {
    return FilterChip(
      label: Text(label),
      selected: value,
      showCheckmark: false,
      avatar: Icon(icon, size: 19, color: value ? _accent : _muted),
      labelStyle: TextStyle(
        color: value ? _accent : Colors.white,
        fontWeight: FontWeight.w500,
      ),
      shape: const StadiumBorder(),
      side: BorderSide(
        color: value ? const Color(0xff638148) : const Color(0xff393d41),
      ),
      backgroundColor: const Color(0xff1a1d20),
      selectedColor: const Color(0xff27331d),
      onSelected: change,
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 32,
      height: 34,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -11,
            top: -5,
            child: Icon(
              Icons.play_arrow_rounded,
              size: 44,
              color: Color(0xff608046),
            ),
          ),
          Positioned(
            left: -3,
            top: -5,
            child: Icon(Icons.play_arrow_rounded, size: 44, color: _accent),
          ),
        ],
      ),
    );
  }
}

class _UrlDialog extends StatefulWidget {
  const _UrlDialog();
  @override
  State<_UrlDialog> createState() => _UrlDialogState();
}

class _UrlDialogState extends State<_UrlDialog> {
  final _field = TextEditingController();
  String? _error;

  void _submit() {
    final value = _field.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      setState(() => _error = 'Enter a valid HTTPS video URL.');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Open video'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste a direct HTTPS media link, such as an MP4 file.',
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _field,
                autofocus: true,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Video URL',
                  border: const OutlineInputBorder(),
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Open')),
      ],
    );
  }
}
