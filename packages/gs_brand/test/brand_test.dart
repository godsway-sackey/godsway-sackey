import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_brand/gs_brand.dart';

void main() {
  test('SoOS accessible four-tab defaults', () {
    expect(GsSizes.navIcon, greaterThanOrEqualTo(34));
    expect(GsSizes.navLabel, greaterThanOrEqualTo(15));
    expect(GsSizes.navHeight, greaterThanOrEqualTo(92));
    expect(GsSizes.minTap, greaterThanOrEqualTo(56));
    expect(GsColors.navActiveRed, const Color(0xFFB42318));
  });
}
