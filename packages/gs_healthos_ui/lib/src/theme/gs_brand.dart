import 'package:flutter/material.dart';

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
    accent: Color(0xFFF4511E),
    utility: Color(0xFF326B8C),
    highlight: Color(0xFFE09F3E),
    card: Color(0xF5FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    border: Color(0xFFD1D5DB),
    muted: Color(0xB3111827),
    accentGlow: Color(0x1FF4511E),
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
