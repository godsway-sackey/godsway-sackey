import 'package:flutter/material.dart';
import 'gs_brand.dart';
import 'gs_spacing.dart';
import 'gs_typography.dart';

abstract final class GsBrandTheme {
  static ThemeData godsway() => _build(GSBrandExtension.godsway);
  static ThemeData sackey() => _build(GSBrandExtension.sackey);
  static ThemeData forMode(GSBrandMode mode) => _build(GSBrandExtension.of(mode));

  static ThemeData _build(GSBrandExtension brand) {
    final textTheme = GSTypography.build(brand);
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: brand.accent,
      onPrimary: Colors.white,
      primaryContainer: brand.accentGlow,
      onPrimaryContainer: brand.primary,
      secondary: brand.utility,
      onSecondary: Colors.white,
      secondaryContainer: brand.utility.withValues(alpha: 0.12),
      onSecondaryContainer: brand.primary,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      surface: brand.cardSolid,
      onSurface: brand.text,
      surfaceContainerLow: brand.card,
      surfaceContainerHighest: brand.background,
      outline: brand.border,
      outlineVariant: brand.border.withValues(alpha: 0.7),
      onSurfaceVariant: brand.muted,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brand.background,
      canvasColor: brand.background,
      dividerColor: brand.border,
      focusColor: brand.accentGlow,
      hoverColor: brand.accent.withValues(alpha: .06),
      fontFamily: brand.bodyFont,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [brand],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: brand.background,
        foregroundColor: brand.primary,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: brand.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: brand.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(brand.cardRadius),
          side: BorderSide(color: brand.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: brand.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, GSSpacing.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: brand.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, GSSpacing.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.primary,
          minimumSize: const Size(0, GSSpacing.primaryButtonHeight),
          side: BorderSide(color: brand.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brand.cardSolid,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: const BorderSide(color: Color(0xFFB3261E)),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: brand.muted),
        hintStyle: textTheme.bodyMedium?.copyWith(color: brand.muted.withValues(alpha: 0.6)),
      ),
    );
  }
}

