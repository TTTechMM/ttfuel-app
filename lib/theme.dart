import 'package:flutter/material.dart';

import 'transaction_type.dart';

/// TT Fuel blue, from the logo.
const brandBlue = Color(0xFF16569C);

/// TT Fuel yellow, from the logo's arrow. Used sparingly: the "+" button and
/// highlights.
const brandYellow = Color(0xFFFDBB5C);

/// Dark enough to read on [brandYellow].
const _onBrandYellow = Color(0xFF2B1700);

/// Bundled so Burmese renders the same on every phone (see pubspec.yaml).
const appFontFamily = 'NotoSansMyanmar';

/// The colours one transaction type is shown in: [foreground] for its icon,
/// [background] for the soft tint behind it.
typedef TransactionTypeSwatch = ({Color foreground, Color background});

/// Each transaction type's colour, read as money: a sell brings money in
/// (green), a buy spends it on fuel (orange), an expense spends it on
/// anything else (sky blue, kept clear of [brandBlue]).
@immutable
class TransactionTypeColors extends ThemeExtension<TransactionTypeColors> {
  const TransactionTypeColors({
    required this.buy,
    required this.sell,
    required this.expense,
  });

  static const light = TransactionTypeColors(
    sell: (foreground: Color(0xFF2E7D32), background: Color(0xFFE3F1E4)),
    buy: (foreground: Color(0xFFE65100), background: Color(0xFFFDE9D9)),
    expense: (foreground: Color(0xFF0288D1), background: Color(0xFFE1F2FB)),
  );

  static const dark = TransactionTypeColors(
    sell: (foreground: Color(0xFF81C784), background: Color(0xFF1E3A20)),
    buy: (foreground: Color(0xFFFFB74D), background: Color(0xFF4A2C10)),
    expense: (foreground: Color(0xFF4FC3F7), background: Color(0xFF0F3446)),
  );

  final TransactionTypeSwatch buy;
  final TransactionTypeSwatch sell;
  final TransactionTypeSwatch expense;

  TransactionTypeSwatch of(TransactionType type) => switch (type) {
    TransactionType.buy => buy,
    TransactionType.sell => sell,
    TransactionType.expense => expense,
  };

  @override
  TransactionTypeColors copyWith({
    TransactionTypeSwatch? buy,
    TransactionTypeSwatch? sell,
    TransactionTypeSwatch? expense,
  }) => TransactionTypeColors(
    buy: buy ?? this.buy,
    sell: sell ?? this.sell,
    expense: expense ?? this.expense,
  );

  @override
  TransactionTypeColors lerp(TransactionTypeColors? other, double t) {
    if (other == null) return this;
    TransactionTypeSwatch mix(
      TransactionTypeSwatch a,
      TransactionTypeSwatch b,
    ) => (
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      background: Color.lerp(a.background, b.background, t)!,
    );
    return TransactionTypeColors(
      buy: mix(buy, other.buy),
      sell: mix(sell, other.sell),
      expense: mix(expense, other.expense),
    );
  }
}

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
    extensions: [
      brightness == Brightness.light
          ? TransactionTypeColors.light
          : TransactionTypeColors.dark,
    ],
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandYellow,
      foregroundColor: _onBrandYellow,
    ),
  );
}
