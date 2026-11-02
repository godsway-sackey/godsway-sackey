import 'package:flutter/material.dart';
import 'gs_brand.dart';

abstract final class GSTypography {
  static const _fallbacks = <String>[
    'SF Pro Text',
    'Segoe UI',
    'Roboto',
    'Helvetica',
    'Arial',
  ];

  static TextTheme build(GSBrandExtension brand) {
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
        brand.name.contains('Sackey') ? FontWeight.w600 : FontWeight.w700;

    return TextTheme(
      displayLarge: style(size: 34, weight: displayWeight, heading: true, height: 1.1, letterSpacing: -0.8),
      displayMedium: style(size: 28, weight: displayWeight, heading: true, height: 1.15, letterSpacing: -0.5),
      headlineLarge: style(size: 24, weight: FontWeight.w700, heading: true, height: 1.2),
      headlineMedium: style(size: 20, weight: FontWeight.w700, heading: true, height: 1.25),
      titleLarge: style(size: 18, weight: FontWeight.w600, heading: true, height: 1.3),
      titleMedium: style(size: 16, weight: FontWeight.w600, heading: false, height: 1.35),
      titleSmall: style(size: 14, weight: FontWeight.w600, heading: false, height: 1.35),
      bodyLarge: style(size: 16, weight: FontWeight.w400, heading: false, height: 1.45),
      bodyMedium: style(size: 14, weight: FontWeight.w400, heading: false, height: 1.4),
      bodySmall: style(size: 12, weight: FontWeight.w500, heading: false, height: 1.35),
      labelLarge: style(size: 15, weight: FontWeight.w600, heading: false, height: 1.2),
      labelMedium: style(size: 13, weight: FontWeight.w600, heading: false, height: 1.2),
      labelSmall: style(size: 11, weight: FontWeight.w600, heading: false, height: 1.2),
    );
  }
}

