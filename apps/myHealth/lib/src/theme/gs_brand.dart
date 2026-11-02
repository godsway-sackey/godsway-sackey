import 'package:flutter/material.dart';

enum GSBrandMode { godsway, sackey }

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

  static const godsway = GSBrandExtension(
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
    cardRadius: 0,
    buttonRadius: 0,
    shadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x08000000), blurRadius: 2, offset: Offset(0, 1)),
    ],
  );

  static const sackey = GSBrandExtension(
    name: 'Sackey',
    background: Color(0xFFF4F1EA),
    text: Color(0xFF27231D),
    primary: Color(0xFF27231D),
    accent: Color(0xFF10B981),
    utility: Color(0xFFD97757),
    highlight: Color(0xFFD97757),
    card: Color(0xE0FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    border: Color(0x2627231D),
    muted: Color(0xA627231D),
    accentGlow: Color(0x2410B981),
    // Sackey is an alternate palette, not an alternate component system.
    // Keep geometry, type, and elevation identical to the Godsway reference so
    // switching theme changes colour only.
    headingFont: 'IBM Plex Sans',
    bodyFont: 'IBM Plex Sans',
    cardRadius: 0,
    buttonRadius: 0,
    shadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x08000000), blurRadius: 2, offset: Offset(0, 1)),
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
  GSBrandExtension lerp(covariant GSBrandExtension? other, double t) {
    if (other == null) return this;
    return GSBrandExtension(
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

extension GSBrandContext on BuildContext {
  GSBrandExtension get gsBrand =>
      Theme.of(this).extension<GSBrandExtension>() ?? GSBrandExtension.godsway;
}
