import 'package:flutter/material.dart';

enum GSBrandMode {
  /// HealthOS primary UI (Charcoal, Crisp White, HealthOS Teal #0D9488)
  godsway,

  /// Alternative CHPS Teal & Cream (Warm Sand #F4F1EA, Deep Slate #27231D, CHPS Teal #0D9488)
  sackey,
}

@immutable
class GSBrandExtension extends ThemeExtension<GSBrandExtension> {
  const GSBrandExtension({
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

  /// HealthOS Green default; preserve type, spacing and clean white layout.
  static const godsway = GSBrandExtension(
    name: 'HealthOS Green',
    background: Color(0xFFF9FAFB),
    text: Color(0xFF111827),
    primary: Color(0xFF111827),
    accent: Color(0xFF0D9488), // HealthOS Teal
    utility: Color(0xFF326B8C), // Medical Slate Blue
    highlight: Color(0xFFE09F3E),
    card: Color(0xF5FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    border: Color(0xFFD1D5DB),
    muted: Color(0xB3111827),
    accentGlow: Color(0x1F0D9488),
    headingFont: 'IBM Plex Sans',
    bodyFont: 'IBM Plex Sans',
    cardRadius: 8,
    buttonRadius: 6,
    shadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x08000000), blurRadius: 2, offset: Offset(0, 1)),
    ],
  );

  /// CHPS Teal & Cream Theme
  static const sackey = GSBrandExtension(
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

  static GSBrandExtension of(GSBrandMode mode) =>
      mode == GSBrandMode.sackey ? sackey : godsway;

  @override
  GSBrandExtension copyWith({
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
    return GSBrandExtension(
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
  ThemeExtension<GSBrandExtension> lerp(
    covariant ThemeExtension<GSBrandExtension>? other,
    double t,
  ) {
    if (other is! GSBrandExtension) return this;
    return GSBrandExtension(
      name: t < 0.5 ? name : other.name,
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
      headingFont: t < 0.5 ? headingFont : other.headingFont,
      bodyFont: t < 0.5 ? bodyFont : other.bodyFont,
      cardRadius: (cardRadius + (other.cardRadius - cardRadius) * t),
      buttonRadius: (buttonRadius + (other.buttonRadius - buttonRadius) * t),
      shadow: other.shadow,
    );
  }
}

extension GSBrandContextExtension on BuildContext {
  GSBrandExtension get gsBrand =>
      Theme.of(this).extension<GSBrandExtension>() ?? GSBrandExtension.godsway;
}
