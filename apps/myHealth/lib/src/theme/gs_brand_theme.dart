import 'package:flutter/material.dart';
import 'gs_brand.dart';
import 'gs_spacing.dart';
import 'gs_typography.dart';

/// Canonical Godsway/Sackey ThemeData builder for myHealth.
abstract final class GsBrandTheme {
  static ThemeData godsway() => _build(GSBrandExtension.godsway);
  static ThemeData sackey() => _build(GSBrandExtension.sackey);
  static ThemeData forMode(GSBrandMode mode) =>
      _build(GSBrandExtension.of(mode));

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
        backgroundColor: Colors.transparent,
        foregroundColor: brand.primary,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: brand.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 78,
        elevation: 0,
        backgroundColor: brand.cardSolid,
        indicatorColor: brand.accentGlow,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 28,
            color: selected ? brand.accent : brand.muted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return (textTheme.labelMedium ?? const TextStyle()).copyWith(
            color: selected ? brand.primary : brand.muted,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 14,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brand.cardSolid,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: brand.muted,
          fontSize: 17,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: brand.muted,
          fontSize: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.buttonRadius),
          borderSide: BorderSide(color: brand.accent, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(
            GSSpacing.preferredTouch,
            GSSpacing.primaryButtonHeight,
          ),
          backgroundColor: brand.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            GSSpacing.preferredTouch,
            GSSpacing.primaryButtonHeight,
          ),
          backgroundColor: brand.accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            GSSpacing.preferredTouch,
            GSSpacing.primaryButtonHeight,
          ),
          foregroundColor: brand.primary,
          side: BorderSide(color: brand.border, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            GSSpacing.preferredTouch,
            GSSpacing.preferredTouch,
          ),
          iconSize: 28,
          foregroundColor: brand.primary,
        ),
      ),
      cardTheme: CardThemeData(
        color: brand.cardSolid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: brand.border, width: 1.2),
        ),
      ),
      dialogTheme: const DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        side: BorderSide(color: brand.border),
      ),
    );
  }
}
