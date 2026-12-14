import 'package:flutter/material.dart';

import 'app_colors_base.dart';

export 'app_colors_base.dart';

/// Semantic colour tokens copied 1:1 from the Figcraft "Design System Master
/// Spec" (Light vs Dark). Components never use raw hex values, they read the
/// [ColorScheme] or [AppPalette].
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.containerLowest,
    required this.containerLow,
    required this.container,
    required this.containerHigh,
    required this.containerHighest,
    required this.scrim,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.tertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.outline,
    required this.outlineVariant,
    required this.error,
    required this.success,
    required this.warning,
    required this.disabled,
  });

  final Brightness brightness;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color containerLowest;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;
  final Color scrim;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color tertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color outline;
  final Color outlineVariant;
  final Color error;
  final Color success;
  final Color warning;
  final Color disabled;

  bool get isDark => brightness == Brightness.dark;

  static const light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFF8FAFC),
    onBackground: Color(0xFF0F172A),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0F172A),
    surfaceVariant: Color(0xFFF1F5F9),
    onSurfaceVariant: Color(0xFF475569),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFF8FAFC),
    container: Color(0xFFFFFFFF),
    containerHigh: Color(0xFFF1F5F9),
    containerHighest: Color(0xFFE2E8F0),
    scrim: Color(0x80000000),
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFEFF6FF),
    onPrimaryContainer: Color(0xFF1D4ED8),
    secondary: Color(0xFF0D9488),
    tertiary: Color(0xFF7C3AED),
    tertiaryContainer: Color(0xFFF5F3FF),
    onTertiaryContainer: Color(0xFF5B21B6),
    outline: Color(0xFFCBD5E1),
    outlineVariant: Color(0xFFE2E8F0),
    error: Color(0xFFDC2626),
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    disabled: Color(0xFF94A3B8),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    background: Color(0xFF10141D),
    onBackground: Color(0xFFF1F5F9),
    surface: Color(0xFF171E2A),
    onSurface: Color(0xFFF1F5F9),
    surfaceVariant: Color(0xFF202A39),
    onSurfaceVariant: Color(0xFFAAB6C5),
    containerLowest: Color(0xFF0C0F16),
    containerLow: Color(0xFF1B2330),
    container: Color(0xFF202A39),
    containerHigh: Color(0xFF293548),
    containerHighest: Color(0xFF334158),
    scrim: Color(0xB3000000),
    primary: Color(0xFF8AB4F8),
    onPrimary: Color(0xFF10223D),
    primaryContainer: Color(0xFF233B63),
    onPrimaryContainer: Color(0xFFD6E5FF),
    secondary: Color(0xFF5EEAD4),
    tertiary: Color(0xFFC084FC),
    tertiaryContainer: Color(0xFF4C1D95),
    onTertiaryContainer: Color(0xFFF3E8FF),
    outline: Color(0xFF465366),
    outlineVariant: Color(0xFF303B4C),
    error: Color(0xFFF87171),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    disabled: Color(0xFF64748B),
  );

  ColorScheme toColorScheme() => ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: isDark ? const Color(0xFF042F2E) : Colors.white,
        tertiary: tertiary,
        onTertiary: isDark ? const Color(0xFF2E1065) : Colors.white,
        tertiaryContainer: tertiaryContainer,
        onTertiaryContainer: onTertiaryContainer,
        error: error,
        onError: isDark ? const Color(0xFF450A0A) : Colors.white,
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        surfaceContainerLowest: containerLowest,
        surfaceContainerLow: containerLow,
        surfaceContainer: container,
        surfaceContainerHigh: containerHigh,
        surfaceContainerHighest: containerHighest,
        outline: outline,
        outlineVariant: outlineVariant,
        scrim: scrim,
        shadow: Colors.black,
      );
}

/// Academic status → fg / bg / border triple ("Phase 4" of the spec).

class StatusStyle {
  const StatusStyle(this.fg, this.bg, this.border);
  final Color fg;
  final Color bg;
  final Color border;
}

class StatusPalette {
  static const _light = <AcademicStatus, StatusStyle>{
    AcademicStatus.notStarted:
        StatusStyle(Color(0xFF475569), Color(0xFFF1F5F9), Color(0xFFCBD5E1)),
    AcademicStatus.inProgress:
        StatusStyle(Color(0xFF1D4ED8), Color(0xFFEFF6FF), Color(0xFFBFDBFE)),
    AcademicStatus.completed:
        StatusStyle(Color(0xFF15803D), Color(0xFFF0FDF4), Color(0xFFBBF7D0)),
    AcademicStatus.overdue:
        StatusStyle(Color(0xFFB91C1C), Color(0xFFFEF2F2), Color(0xFFFECACA)),
    AcademicStatus.extended:
        StatusStyle(Color(0xFFB45309), Color(0xFFFFFBEB), Color(0xFFFDE68A)),
  };

  static const _dark = <AcademicStatus, StatusStyle>{
    AcademicStatus.notStarted:
        StatusStyle(Color(0xFFAAB6C5), Color(0xFF1B2330), Color(0xFF303B4C)),
    AcademicStatus.inProgress:
        StatusStyle(Color(0xFF8AB4F8), Color(0xFF233B63), Color(0xFF465366)),
    AcademicStatus.completed:
        StatusStyle(Color(0xFF4ADE80), Color(0xFF14422A), Color(0xFF166534)),
    AcademicStatus.overdue:
        StatusStyle(Color(0xFFF87171), Color(0xFF451A1A), Color(0xFF7F1D1D)),
    AcademicStatus.extended:
        StatusStyle(Color(0xFFFBBF24), Color(0xFF45260A), Color(0xFF78350F)),
  };

  static StatusStyle of(AcademicStatus s, Brightness b) =>
      (b == Brightness.dark ? _dark : _light)[s]!;
}

/// Accent colours a course can use (matches the colours used in the design).
class CourseColors {
  static const List<String> hex = [
    '#2563EB', // blue
    '#0D9488', // teal
    '#7C3AED', // violet
    '#D97706', // amber
    '#DC2626', // red
    '#0EA5E9', // sky
    '#DB2777', // pink
    '#65A30D', // lime
  ];

  static Color parse(String value) {
    var h = value.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    return Color(int.tryParse(h, radix: 16) ?? 0xFF2563EB);
  }

  /// Dark mode needs lighter accents to keep contrast (same idea as the
  /// design's `primary` going from #2563EB to #8AB4F8).
  static Color forBrightness(Color c, Brightness b) {
    if (b == Brightness.light) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + 0.22).clamp(0.0, 0.8))
        .withSaturation((hsl.saturation * 0.9).clamp(0.0, 1.0))
        .toColor();
  }
}

extension ColorAlpha on Color {
  /// Version independent replacement for `withOpacity`.
  Color o(double opacity) => withAlpha((opacity * 255).round().clamp(0, 255));
}
