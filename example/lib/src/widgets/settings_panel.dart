import 'package:material_ui/material_ui.dart';

import '../demo_state.dart';
import '../tokens.dart';
import 'app_sheet.dart';

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.state});
  final DemoState state;

  Future<void> _pickPosition(BuildContext context) async {
    final s = state.strings;
    final choice = await showOptionSheet<VideoPosition>(
      context,
      title: s.alignment,
      selected: state.position,
      options: [
        for (final position in VideoPosition.values)
          SheetOption(position, position.label(s), icon: position.icon),
      ],
    );
    if (choice != null) state.setPosition(choice);
  }

  @override
  Widget build(BuildContext context) {
    final s = state.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(s.settings, style: AppText.section),
        ),
        const SizedBox(height: 12),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _Row(
                icon: Icons.picture_in_picture_alt_rounded,
                title: s.alignment,
                value: state.position.label(s),
                onTap: () => _pickPosition(context),
              ),
              const _Line(),
              MergeSemantics(
                child: _Row(
                  icon: Icons.blur_on_rounded,
                  title: s.glass,
                  hint: s.glassHint,
                  onTap: () => state.setGlass(!state.glass),
                  trailing: Switch(
                    value: state.glass,
                    onChanged: state.setGlass,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    thickness: 1,
    indent: 66,
    color: AppColors.divider,
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.onTap,
    this.hint,
    this.value,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? hint, value;

  /// Replaces the chevron.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 66),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.item),
                  if (hint != null)
                    Text(hint!, style: AppText.body.copyWith(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (value != null)
              Flexible(flex: 0, child: Text(value!, style: AppText.body)),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
          ],
        ),
      ),
    ),
  );
}
