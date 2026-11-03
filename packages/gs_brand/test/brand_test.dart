import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_brand/gs_brand.dart';

void main() {
  test('GS navigation tokens use readable content and accessible target geometry', () {
    // The icon is visual content, not the hit target. GsBottomNav's
    // actual tappable regions are measured in gs_ui widget tests.
    expect(GsSizes.navIcon, greaterThanOrEqualTo(24));
    expect(GsSizes.navLabel, greaterThanOrEqualTo(12));
    expect(GsSizes.navHeight, greaterThanOrEqualTo(60));
    expect(GsSizes.minTap, greaterThanOrEqualTo(48));
    expect(GsColors.navActiveRed, const Color(0xFFB42318));
  });
}
