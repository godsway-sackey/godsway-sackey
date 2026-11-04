import 'package:flutter/material.dart';

/// HealthOS-only legacy UI compatibility. The active HealthOS theme lives in
/// lib/src/theme; new features should not depend on these older symbols.
/// Preserves existing clinical widget APIs and legacy layout dimensions.

// Retained implementation: gs_brand.dart
enum HealthOSBrandMode { godsway, sackey, chpsTeal }

@immutable
class HealthOSBrandExtension extends ThemeExtension<HealthOSBrandExtension> {
  const HealthOSBrandExtension({
    required this.name,
    required this.background,
    required this.text,
    required this.primary,
    required this.accent,
    required this.utility,
    required this.highlight,
    required this.card,
    required this.cardSolid,
    required this.border,
    required this.muted,
    required this.accentGlow,
    required this.headingFont,
    required this.bodyFont,
    required this.cardRadius,
    required this.buttonRadius,
    required this.shadow,
  });

  final String name;
  final Color background;
  final Color text;
  final Color primary;
  final Color accent;
  final Color utility;
  final Color highlight;
  final Color card;
  final Color cardSolid;
  final Color border;
  final Color muted;
  final Color accentGlow;
  final String headingFont;
  final String bodyFont;
  final double cardRadius;
  final double buttonRadius;
  final List<BoxShadow> shadow;

  Color get canvas => background;
  Color get divider => border;
  Color get textPrimary => text;

  static const godsway = HealthOSBrandExtension(
    name: 'Godsway',
    background: Color(0xFFF9FAFB),
    text: Color(0xFF111827),
    primary: Color(0xFF111827),
    accent: Color(0xFF0D9488),
    utility: Color(0xFF326B8C),
    highlight: Color(0xFFE09F3E),
    card: Color(0xF5FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    border: Color(0xFFD1D5DB),
    muted: Color(0xB3111827),
    accentGlow: Color(0x1F0D9488),
    headingFont: 'IBM Plex Sans',
    bodyFont: 'IBM Plex Sans',
    cardRadius: 4,
    buttonRadius: 2,
    shadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x08000000), blurRadius: 2, offset: Offset(0, 1)),
    ],
  );

  /// CHPS Teal & Cream Theme (Exact live CHPS tokens from chps_app)
  static const chpsTeal = HealthOSBrandExtension(
    name: 'CHPS Teal & Cream',
    background: Color(0xFFF4F1EA), // Warm Sand
    text: Color(0xFF27231D), // Deep Slate
    primary: Color(0xFF27231D),
    accent: Color(0xFF0D9488), // CHPS Teal
    utility: Color(0xFFD97757), // Terracotta
    highlight: Color(0xFFD97757),
    card: Color(0xF5FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    border: Color(0x2E27231D),
    muted: Color(0xA627231D),
    accentGlow: Color(0x240D9488),
    headingFont: 'Lora',
    bodyFont: 'Work Sans',
    cardRadius: 12,
    buttonRadius: 8,
    shadow: [
      BoxShadow(color: Color(0x1227231D), blurRadius: 12, offset: Offset(0, 4)),
      BoxShadow(color: Color(0x0A27231D), blurRadius: 4, offset: Offset(0, 2)),
    ],
  );

  /// Preserved for backwards compatibility, mapped to CHPS Teal
  static const sackey = chpsTeal;

  static HealthOSBrandExtension of(HealthOSBrandMode mode) => switch (mode) {
    HealthOSBrandMode.godsway => godsway,
    HealthOSBrandMode.sackey => chpsTeal,
    HealthOSBrandMode.chpsTeal => chpsTeal,
  };

  @override
  HealthOSBrandExtension copyWith({
    String? name,
    Color? background,
    Color? text,
    Color? primary,
    Color? accent,
    Color? utility,
    Color? highlight,
    Color? card,
    Color? cardSolid,
    Color? border,
    Color? muted,
    Color? accentGlow,
    String? headingFont,
    String? bodyFont,
    double? cardRadius,
    double? buttonRadius,
    List<BoxShadow>? shadow,
  }) {
    return HealthOSBrandExtension(
      name: name ?? this.name,
      background: background ?? this.background,
      text: text ?? this.text,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      utility: utility ?? this.utility,
      highlight: highlight ?? this.highlight,
      card: card ?? this.card,
      cardSolid: cardSolid ?? this.cardSolid,
      border: border ?? this.border,
      muted: muted ?? this.muted,
      accentGlow: accentGlow ?? this.accentGlow,
      headingFont: headingFont ?? this.headingFont,
      bodyFont: bodyFont ?? this.bodyFont,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  HealthOSBrandExtension lerp(covariant HealthOSBrandExtension? other, double t) {
    if (other == null) return this;
    return HealthOSBrandExtension(
      name: t < .5 ? name : other.name,
      background: Color.lerp(background, other.background, t)!,
      text: Color.lerp(text, other.text, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      utility: Color.lerp(utility, other.utility, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSolid: Color.lerp(cardSolid, other.cardSolid, t)!,
      border: Color.lerp(border, other.border, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accentGlow: Color.lerp(accentGlow, other.accentGlow, t)!,
      headingFont: t < .5 ? headingFont : other.headingFont,
      bodyFont: t < .5 ? bodyFont : other.bodyFont,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      buttonRadius: buttonRadius + (other.buttonRadius - buttonRadius) * t,
      shadow: t < .5 ? shadow : other.shadow,
    );
  }
}

extension HealthOSBrandContext on BuildContext {
  HealthOSBrandExtension get healthOSBrand {
    final ext = Theme.of(this).extension<HealthOSBrandExtension>();
    if (ext != null) return ext;

    // Adaptive fallback inspecting live ColorScheme to prevent orange bleed in Teal mode
    final primary = Theme.of(this).colorScheme.primary;
    if (primary == const Color(0xFF0D9488) ||
        (primary.g > primary.r && primary.g > 0.45)) {
      return HealthOSBrandExtension.chpsTeal;
    }
    return HealthOSBrandExtension.godsway;
  }
}

// Retained implementation: gs_spacing.dart
abstract final class HealthOSSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const base = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
  static const huge = 48.0;

  static const minTouch = 44.0;
  static const preferredTouch = 48.0;
  static const fieldHeight = 52.0;
  static const primaryButtonHeight = 56.0;
  static const phonePagePadding = 22.0;
}

// Retained implementation: gs_typography.dart
abstract final class HealthOSTypography {
  static const _fallbacks = <String>[
    'SF Pro Text',
    'Segoe UI',
    'Roboto',
    'Helvetica',
    'Arial',
  ];

  static TextTheme build(HealthOSBrandExtension brand) {
    TextStyle style({
      required double size,
      required FontWeight weight,
      required bool heading,
      double? height,
      double? letterSpacing,
    }) {
      return TextStyle(
        fontFamily: heading ? brand.headingFont : brand.bodyFont,
        fontFamilyFallback: _fallbacks,
        fontSize: size,
        fontWeight: weight,
        color: brand.text,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    final displayWeight =
        brand.name == 'Sackey' ? FontWeight.w600 : FontWeight.w700;

    return TextTheme(
      displayLarge: style(size: 40, weight: displayWeight, heading: true, height: 1.05, letterSpacing: -1),
      displayMedium: style(size: 34, weight: displayWeight, heading: true, height: 1.08, letterSpacing: -.7),
      headlineLarge: style(size: 30, weight: FontWeight.w600, heading: true, height: 1.12),
      headlineMedium: style(size: 26, weight: FontWeight.w600, heading: true, height: 1.16),
      titleLarge: style(size: 22, weight: FontWeight.w600, heading: true, height: 1.2),
      titleMedium: style(size: 18, weight: FontWeight.w600, heading: false, height: 1.25),
      bodyLarge: style(size: 18, weight: FontWeight.w400, heading: false, height: 1.48),
      bodyMedium: style(size: 16, weight: FontWeight.w400, heading: false, height: 1.45),
      bodySmall: style(size: 14, weight: FontWeight.w500, heading: false, height: 1.4),
      labelLarge: style(size: 18, weight: FontWeight.w600, heading: false, height: 1.2),
      labelMedium: style(size: 15, weight: FontWeight.w600, heading: false, height: 1.2),
    );
  }
}

// Retained implementation: gs_brand_theme.dart
/// Canonical Godsway/Sackey ThemeData builder for myHealth.
abstract final class HealthOSTheme {
  static ThemeData godsway() => _build(HealthOSBrandExtension.godsway);
  static ThemeData sackey() => _build(HealthOSBrandExtension.sackey);
  static ThemeData chpsTeal() => _build(HealthOSBrandExtension.chpsTeal);
  static ThemeData forMode(HealthOSBrandMode mode) => _build(HealthOSBrandExtension.of(mode));

  static ThemeData _build(HealthOSBrandExtension brand) {
    final textTheme = HealthOSTypography.build(brand);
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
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
          minimumSize: const Size(HealthOSSpacing.preferredTouch, HealthOSSpacing.primaryButtonHeight),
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
          minimumSize: const Size(HealthOSSpacing.preferredTouch, HealthOSSpacing.primaryButtonHeight),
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
          minimumSize: const Size(HealthOSSpacing.preferredTouch, HealthOSSpacing.primaryButtonHeight),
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
          minimumSize: const Size(HealthOSSpacing.preferredTouch, HealthOSSpacing.preferredTouch),
          iconSize: 28,
          foregroundColor: brand.primary,
        ),
      ),
      cardTheme: CardThemeData(
        color: brand.cardSolid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(brand.cardRadius),
          side: BorderSide(color: brand.border, width: 1.2),
        ),
      ),
    );
  }
}
