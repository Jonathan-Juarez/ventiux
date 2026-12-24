import 'package:flutter/material.dart';

// Tokens de espaciado basados en rejilla de 8pt y radios consistentes
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusSm = 12;
  static const double radiusMd = 16;
  static const double radiusLg = 24;
  static const double radiusPill = 999;

  static final BorderRadius borderSmall = BorderRadius.circular(radiusSm);
  static final BorderRadius borderMedium = BorderRadius.circular(radiusMd);
  static final BorderRadius borderLarge = BorderRadius.circular(radiusLg);
  static final BorderRadius borderPill = BorderRadius.circular(radiusPill);
}
