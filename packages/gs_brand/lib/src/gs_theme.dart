import 'package:flutter/material.dart';
import 'generated_tokens.dart';

/// Godsway Sackey Open Canvas Theme. Contrast is maintained by using dark ink over light canvas
/// and white over the darker active-nav red.
class GsTheme {
  GsTheme._();

  /// Default baseline theme
  static ThemeData get light => lightFor(primaryColor: GsColors.teal);

  /// Church theme — Royal Purple / Violet (#7C3AED)
  static ThemeData get church => lightFor(
        primaryColor: GsColors.purple,
        softTint: GsColors.softPurple,
      );

  /// Store theme — Emerald Green (#10B981)
  static ThemeData get store => lightFor(
        primaryColor: GsColors.emerald,
        softTint: const Color(0xFFECFDF5),
      );

  /// QualiCode theme — Cobalt Blue (#2563EB)
  static ThemeData get qualicode => lightFor(
        primaryColor: GsColors.blue,
        softTint: const Color(0xFFEFF6FF),
      );

  /// Extract theme — Warm Amber / Gold (#D97706)
  static ThemeData get extract => lightFor(
        primaryColor: const Color(0xFFD97706),
        softTint: const Color(0xFFFFFBEB),
      );

  /// EMR theme — Medical Crimson / Ruby Rose (#E11D48)
  static ThemeData get emr => lightFor(
        primaryColor: GsColors.crimson,
        softTint: GsColors.softCrimson,
      );

  /// Wealth theme — Indigo Sapphire (#4F46E5)
  static ThemeData get wealth => lightFor(
        primaryColor: GsColors.indigo,
        softTint: GsColors.softIndigo,
      );

  /// Dynamic themed variant tailored to any signature brand color with modern liquid styling
  static ThemeData lightFor({
    required Color primaryColor,
    Color? softTint,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    ).copyWith(
      primary: primaryColor,
      onPrimary: Colors.white,
      surface: GsColors.surface,
      onSurface: GsColors.ink,
      outline: primaryColor.withValues(alpha: 0.18),
      error: GsColors.navActiveRed,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: GsColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: GsColors.canvas,
        foregroundColor: GsColors.ink,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 18, color: GsColors.ink),
        bodyMedium: TextStyle(fontSize: 17, color: GsColors.ink),
        labelLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.95),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: primaryColor.withValues(alpha: 0.20)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: GsColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        labelStyle: const TextStyle(fontSize: 17),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(GsSizes.minTap),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 1,
          shadowColor: primaryColor.withValues(alpha: 0.25),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          elevation: 1,
          shadowColor: primaryColor.withValues(alpha: 0.20),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
  }
}

// Backward compatibility aliases
typedef SoosTheme = GsTheme;
typedef gsTheme = GsTheme;

