import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Rounded bottom sheet with a title, sized to its content.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  // Light enough to keep the player visible behind the sheet.
  barrierColor: const Color(0x52000000),
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 300),
          reverseDuration: Duration(milliseconds: 220),
        ),
  builder: builder,
);

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: AppText.section),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class SheetOption<T> {
  const SheetOption(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Single choice list that closes with the chosen value.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required T selected,
  required List<SheetOption<T>> options,
}) => showAppSheet<T>(
  context,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(title),
          for (final option in options)
            Semantics(
              selected: option.value == selected,
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                minTileHeight: 56,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: option.icon == null
                    ? null
                    : Icon(
                        option.icon,
                        color: option.value == selected
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                title: Text(
                  option.label,
                  style: AppText.item.copyWith(
                    color: option.value == selected ? AppColors.accent : null,
                  ),
                ),
                trailing: option.value == selected
                    ? const Icon(Icons.check_rounded, color: AppColors.accent)
                    : null,
                onTap: () => Navigator.pop(context, option.value),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  ),
);
