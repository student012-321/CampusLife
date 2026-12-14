import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Spacing / radius scales ("SpacingScale" & "RadiusScale" in the design).
class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double card = 14;
  static const double lg = 16;
  static const double pill = 999;
}

/// Single place to change the app font. The design uses *B Nazanin* which is
/// a commercial font, so Vazirmatn (free, OFL) is bundled by default. To use
/// B Nazanin copy the .ttf files to assets/fonts, declare them in pubspec.yaml
/// and change [family] below.
class AppFonts {
  static const String family = 'Vazirmatn';
}

/// Typography ramp from the spec (size / line height / weight).
class AppText {
  static TextStyle _s(double size, double height, FontWeight w) => TextStyle(
        fontFamily: AppFonts.family,
        fontSize: size,
        height: height / size,
        fontWeight: w,
      );

  static TextStyle displayLarge = _s(30, 38, FontWeight.w700);
  static TextStyle headlineMedium = _s(22, 28, FontWeight.w700);
  static TextStyle titleLarge = _s(18, 24, FontWeight.w700);
  static TextStyle titleMedium = _s(15, 22, FontWeight.w500);
  static TextStyle bodyLarge = _s(14, 22, FontWeight.w400);
  static TextStyle bodyMedium = _s(12, 18, FontWeight.w400);
  static TextStyle labelMedium = _s(11, 16, FontWeight.w700);
  static TextStyle caption = _s(10, 14, FontWeight.w400);

  /// Free form helper for sizes used directly on the screens (13 / 16 ...).
  static TextStyle of(double size,
          {FontWeight w = FontWeight.w400, double? h}) =>
      _s(size, h ?? size * 1.55, w);
}

class AppTheme {
  static ThemeData light() => _build(AppPalette.light);
  static ThemeData dark() => _build(AppPalette.dark);

  static ThemeData _build(AppPalette p) {
    final scheme = p.toColorScheme();
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: p.brightness,
      fontFamily: AppFonts.family,
    );
    final text = base.textTheme
        .apply(
          fontFamily: AppFonts.family,
          bodyColor: p.onSurface,
          displayColor: p.onSurface,
        )
        .copyWith(
          displayLarge: AppText.displayLarge,
          headlineMedium: AppText.headlineMedium,
          titleLarge: AppText.titleLarge,
          titleMedium: AppText.titleMedium,
          bodyLarge: AppText.bodyLarge,
          bodyMedium: AppText.bodyMedium,
          labelMedium: AppText.labelMedium,
          bodySmall: AppText.caption,
        );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c, width: w),
        );
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      textTheme: text,
      dividerColor: p.outlineVariant,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: p.container,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: p.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: p.isDark ? p.containerLow : p.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: AppText.of(12).copyWith(color: p.onSurfaceVariant),
        labelStyle: AppText.of(12).copyWith(color: p.onSurfaceVariant),
        border: border(p.outlineVariant),
        enabledBorder: border(p.outlineVariant),
        focusedBorder: border(p.primary, 1.6),
        errorBorder: border(p.error),
        focusedErrorBorder: border(p.error, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
          textStyle: AppText.of(13, w: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          side: BorderSide(color: p.outline),
          foregroundColor: p.onSurface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
          textStyle: AppText.of(13, w: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: AppText.of(12, w: FontWeight.w700),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? p.primary : p.outline),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: p.outline, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? p.primary : null),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.primary,
        inactiveTrackColor: p.containerHighest,
        thumbColor: p.primary,
        trackHeight: 5,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            p.isDark ? p.containerHighest : const Color(0xFF0F172A),
        contentTextStyle:
            AppText.of(12).copyWith(color: const Color(0xFFF1F5F9)),
        actionTextColor: p.isDark ? p.primary : const Color(0xFF8AB4F8),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
