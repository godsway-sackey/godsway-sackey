import 'package:flutter/material.dart';
import 'gs_brand.dart';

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
