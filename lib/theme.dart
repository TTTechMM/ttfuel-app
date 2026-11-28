import 'package:flutter/material.dart';

/// TT Fuel blue, from the logo.
const brandBlue = Color(0xFF16569C);

/// TT Fuel yellow, from the logo's arrow. Used sparingly: the "+" button and
/// highlights.
const brandYellow = Color(0xFFFDBB5C);

/// Dark enough to read on [brandYellow].
const _onBrandYellow = Color(0xFF2B1700);

/// Bundled so Burmese renders the same on every phone (see pubspec.yaml).
const appFontFamily = 'NotoSansMyanmar';

/// The Material 3 theme for [brightness], seeded from [brandBlue].
///
/// Light mode uses the brand blue itself as primary; dark mode keeps the
/// seed's lighter blue, which reads on a dark surface.
ThemeData appTheme(Brightness brightness) {
  final seeded = ColorScheme.fromSeed(
    seedColor: brandBlue,
    brightness: brightness,
  );
  final scheme = seeded.copyWith(
    primary: brightness == Brightness.light ? brandBlue : null,
    tertiary: brandYellow,
    onTertiary: _onBrandYellow,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: appFontFamily,
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandYellow,
      foregroundColor: _onBrandYellow,
    ),
  );
}
