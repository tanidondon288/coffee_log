import 'package:flutter/material.dart';

/// Stage 1 of the map: one colour, darker for more cups.
const Color shadeLight = Color(0xFFE2B27C);
const Color shadeDark = Color(0xFF3B2417);
const Color noCupsColor = Color(0xFFE4DCCF);

/// Colour for a country with [cups] cups when the busiest country has
/// [maxCups]. Countries with no cups stay grey.
Color shadeFor(double cups, double maxCups) {
  if (cups <= 0 || maxCups <= 0) return noCupsColor;
  final t = (cups / maxCups).clamp(0.0, 1.0);
  return Color.lerp(shadeLight, shadeDark, t)!;
}

/// Colours keyed by country code, for SimpleMap's `colors` parameter.
Map<String, Color> shadeMap(Map<String, double> cupsByCountry) {
  final maxCups = cupsByCountry.values.fold<double>(0, (a, b) => a > b ? a : b);
  return {
    for (final e in cupsByCountry.entries)
      if (e.value > 0) e.key: shadeFor(e.value, maxCups),
  };
}

/// Cups shown to one decimal place, e.g. 0.333… → "0.3".
String formatCups(double cups) {
  final rounded = (cups * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
}

/// 国旗の濃さ。1杯だけの国も見えるように、いちばん薄くても少し残す。
double flagOpacity(double share) => 0.3 + 0.7 * share.clamp(0.0, 1.0);
