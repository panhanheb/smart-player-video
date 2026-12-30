import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const background = Color(0xff0e0f11);
  static const surface = Color(0xff1a1c20);
  static const surfaceHigh = Color(0xff26292f);
  static const accent = Color(0xffc0fa72);
  static const accentSurface = Color(0xff27331d);
  static const text = Color(0xfff7f8fa);
  static const textSecondary = Color(0xffb6bac2);
  static const divider = Color(0x14ffffff);
}

abstract final class AppSpacing {
  static const screen = 16.0;
  static const section = 24.0;
  static const radius = 20.0;
  static const radiusSmall = 16.0;
}

abstract final class AppMotion {
  static const theme = Duration(milliseconds: 250);

  /// Zero when the system asks for reduced motion.
  static Duration of(BuildContext context, [Duration duration = theme]) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

abstract final class AppText {
  static const family = 'Inter';

  static TextStyle _style(double size, FontWeight weight, Color color) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        // Inter is a variable font.
        fontVariations: [FontVariation.weight(weight.value.toDouble())],
        color: color,
      );

  static final headline = _style(26, FontWeight.w700, AppColors.text);
  static final brand = _style(18, FontWeight.w700, AppColors.text);
  static final section = _style(18, FontWeight.w700, AppColors.text);
  static final item = _style(15, FontWeight.w600, AppColors.text);
  static final label = _style(13, FontWeight.w600, AppColors.text);
  static final body = _style(14, FontWeight.w400, AppColors.textSecondary);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.background,
    secondary: AppColors.accent,
    onSecondary: AppColors.background,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: Color(0xff3a3e45),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: AppText.family,
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: Color(0xff4a4e56),
      constraints: BoxConstraints(maxWidth: 640),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: AppText.item,
        minimumSize: const Size(64, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: AppText.label,
        minimumSize: const Size(48, 48),
      ),
    ),
  );
}
