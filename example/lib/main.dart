import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/demo_state.dart';
import 'src/home_page.dart';
import 'src/tokens.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/Inter-OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Inter'], text);
  });
  runApp(const PlayerDemo());
}

class PlayerDemo extends StatefulWidget {
  const PlayerDemo({super.key});

  @override
  State<PlayerDemo> createState() => _PlayerDemoState();
}

class _PlayerDemoState extends State<PlayerDemo> {
  final _state = DemoState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Video Player Smart',
    theme: buildTheme(),
    home: HomePage(state: _state),
  );
}
