import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';

/// Theme modes derived directly from `/Users/gee/Projects/godsway-sackey/profile`
/// (`profile/index.html`, `profile/assets/css/profile.css`, and `profile/brand.md`).
enum ProfileThemeMode {
  /// Default Profile theme (`profile/index.html` & `profile.css` Studio Minimal):
  /// Canvas `#F5F5F7`, Card `#FFFFFF`, Graphite Ink `#1D1D1F`, Silver `#B7B9BD`, Active Green `#28A745`
  studioMinimal,

  /// Profile Civic theme (`profile/brand.md` Section 2d):
  /// Warm Paper `#F4F1E8`, Deep Teal `#0A7C75`, Primary `#102A2C`, Gold `#E09F3E`
  civicTeal,

  /// Profile Commons / Portfolio theme (`profile/brand.md` Section 2b):
  /// Aged Paper `#F4F1EA`, Warm Ink `#27231D`, Emerald `#10B981`, Rust `#D97757`
  commonsWarm,
}

extension ProfileThemeModeX on ProfileThemeMode {
  String get label {
    switch (this) {
      case ProfileThemeMode.studioMinimal:
        return 'Profile Studio (Graphite & Silver)';
      case ProfileThemeMode.civicTeal:
        return 'Profile Civic (Warm Paper & Teal)';
      case ProfileThemeMode.commonsWarm:
        return 'Profile Commons (Editorial Emerald)';
    }
  }

  String get shortTag {
    switch (this) {
      case ProfileThemeMode.studioMinimal:
        return 'STUDIO';
      case ProfileThemeMode.civicTeal:
        return 'CIVIC';
      case ProfileThemeMode.commonsWarm:
        return 'COMMONS';
    }
  }
}

/// Canonical color palette matching `/Users/gee/Projects/godsway-sackey/profile`
class ProfilePalette {
  final Color bgCanvas;
  final Color cardSurface;
  final Color textMain;
  final Color textMuted;
  final Color primary;
  final Color accent;
  final Color border;
  final Color silver;
  final Color statusGreen;
  final Color statusGlow;
  final Color warningAmber;
  final Color dangerRed;
  final double cardRadius;

  Color get canvas => bgCanvas;
  Color get surface => cardSurface;
  Color get surfaceMuted => bgCanvas;
  Color get textPrimary => textMain;
  Color get divider => border;
  Color get statusActive => statusGreen;
  Color get statusWarning => warningAmber;

  const ProfilePalette({
    required this.bgCanvas,
    required this.cardSurface,
    required this.textMain,
    required this.textMuted,
    required this.primary,
    required this.accent,
    required this.border,
    required this.silver,
    required this.statusGreen,
    required this.statusGlow,
    required this.warningAmber,
    required this.dangerRed,
    required this.cardRadius,
  });

  /// Exact tokens from `profile/index.html` and `profile/assets/css/profile.css`
  static const studioMinimal = ProfilePalette(
    bgCanvas: Color(0xFFF5F5F7), // --bg-canvas: #F5F5F7
    cardSurface: Color(0xFFFFFFFF), // --card-surface: #FFFFFF
    textMain: Color(0xFF1D1D1F), // --text-main: #1D1D1F
    textMuted: Color(0xFF6E6E73), // --color-muted: #6E6E73
    primary: Color(0xFF1D1D1F), // --color-primary: #1D1D1F
    accent: Color(0xFF1D1D1F), // --color-accent: #1D1D1F
    border: Color(0xFFD2D2D7), // --color-border: #D2D2D7
    silver: Color(0xFFB7B9BD), // --accent-silver: #B7B9BD
    statusGreen: Color(0xFF28A745), // --color-highlight: #28A745
    statusGlow: Color(0x2928A745), // rgba(40, 167, 69, 0.16)
    warningAmber: Color(0xFFD97706),
    dangerRed: Color(0xFFB42318),
    cardRadius: 24.0, // border-radius: 24px in profile/index.html
  );

  /// Exact tokens from `profile/brand.md` Civic theme
  static const civicTeal = ProfilePalette(
    bgCanvas: Color(0xFFF4F1E8), // --bg-main: #F4F1E8
    cardSurface: Color(0xFFFFFFFF),
    textMain: Color(0xFF17211F), // --text-main: #17211F
    textMuted: Color(0xFF53605D),
    primary: Color(0xFF102A2C), // --color-primary: #102A2C
    accent: Color(0xFF0A7C75), // --color-accent: #0A7C75
    border: Color(0xFFD8D5CC), // --color-border: #D8D5CC
    silver: Color(0xFFB8B4A9),
    statusGreen: Color(0xFF0A7C75),
    statusGlow: Color(0x1F0A7C75),
    warningAmber: Color(0xFFE09F3E), // --color-highlight: #E09F3E
    dangerRed: Color(0xFFB42318),
    cardRadius: 16.0,
  );

  /// Exact tokens from `profile/brand.md` Commons / Portfolio theme
  static const commonsWarm = ProfilePalette(
    bgCanvas: Color(0xFFF4F1EA), // --bg-main: #F4F1EA
    cardSurface: Color(0xFFFFFFFF),
    textMain: Color(0xFF27231D), // --text-main: #27231D
    textMuted: Color(0xFF6B655E),
    primary: Color(0xFF27231D),
    accent: Color(0xFF10B981), // --color-accent: #10B981
    border: Color(0xFFDCD6CC),
    silver: Color(0xFFC2BBB0),
    statusGreen: Color(0xFF10B981),
    statusGlow: Color(0x1F10B981),
    warningAmber: Color(0xFFD97757), // --color-utility: #D97757
    dangerRed: Color(0xFFB42318),
    cardRadius: 20.0,
  );

  static ProfilePalette of(ProfileThemeMode mode) {
    switch (mode) {
      case ProfileThemeMode.studioMinimal:
        return studioMinimal;
      case ProfileThemeMode.civicTeal:
        return civicTeal;
      case ProfileThemeMode.commonsWarm:
        return commonsWarm;
    }
  }
}

class ProfileTheme {
  ProfileTheme._();

  static ThemeData build(ProfileThemeMode mode) {
    final p = ProfilePalette.of(mode);
    final base = GsTheme.lightFor(
      primaryColor: p.accent,
      softTint: p.bgCanvas,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.statusGreen,
      onSecondary: Colors.white,
      surface: p.cardSurface,
      onSurface: p.textMain,
      outline: p.silver,
      error: p.dangerRed,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bgCanvas,
      dividerColor: p.border,
      appBarTheme: AppBarTheme(
        backgroundColor: p.bgCanvas,
        foregroundColor: p.textMain,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: p.textMain,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.cardRadius),
          side: BorderSide(color: p.silver, width: 1.0),
        ),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(fontSize: 17, color: p.textMain, height: 1.5),
        bodyMedium: TextStyle(fontSize: 16, color: p.textMain, height: 1.5),
        labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.textMain),
        titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.textMain),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: p.textMain,
          letterSpacing: -0.4,
        ),
        headlineSmall: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: p.textMain,
          letterSpacing: -0.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.cardSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.silver),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accent, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(fontSize: 16, color: p.textMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(88, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textMain,
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: p.silver, width: 1.2),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textMain,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.bgCanvas,
        selectedColor: p.accent,
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textMain),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    );
  }
}

/// Signature `.portfolio-card` container from `/Users/gee/Projects/godsway-sackey/profile/index.html`
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.palette = ProfilePalette.studioMinimal,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final ProfilePalette palette;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(palette.cardRadius),
        border: Border.all(
          color: borderColor ?? palette.silver,
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000), // rgba(0, 0, 0, 0.04)
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x05000000), // rgba(0, 0, 0, 0.02)
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(palette.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(palette.cardRadius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Section heading with top silver rule matching `.section-heading` in `profile/index.html`
class ProfileSectionHeader extends StatelessWidget {
  const ProfileSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.palette = ProfilePalette.studioMinimal,
    this.showTopBorder = true,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;
  final ProfilePalette palette;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: showTopBorder ? 14 : 4, bottom: 10),
      decoration: showTopBorder
          ? BoxDecoration(
              border: Border(top: BorderSide(color: palette.silver, width: 1.0)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    eyebrow!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: palette.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: palette.textMain,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 14,
                      color: palette.textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Pill status badge matching Studio Minimal active status indicators
class ProfileStatusBadge extends StatelessWidget {
  const ProfileStatusBadge({
    super.key,
    required this.label,
    this.color,
    this.palette,
    this.icon,
  });

  final String label;
  final Color? color;
  final ProfilePalette? palette;
  final IconData? icon;

  Color _resolveColor() {
    if (color != null) return color!;
    final p = palette ?? ProfilePalette.studioMinimal;
    final norm = label.toLowerCase();
    if (norm.contains('active') ||
        norm.contains('approved') ||
        norm.contains('completed') ||
        norm.contains('for sale') ||
        norm.contains('paid')) {
      return p.statusGreen;
    }
    if (norm.contains('trial') ||
        norm.contains('pending') ||
        norm.contains('requested') ||
        norm.contains('new') ||
        norm.contains('lead') ||
        norm.contains('assessing') ||
        norm.contains('quoted')) {
      return p.warningAmber;
    }
    if (norm.contains('declined') || norm.contains('suspended')) {
      return p.dangerRed;
    }
    return p.textMain;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor = _resolveColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: effectiveColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: effectiveColor),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: effectiveColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: effectiveColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
