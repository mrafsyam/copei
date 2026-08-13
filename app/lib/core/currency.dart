import 'package:intl/intl.dart';

/// MYR display formatting used everywhere a price is shown — real
/// thousands-grouping via `NumberFormat` (e.g. "RM 1,234.50"), instead of
/// the plain `'RM${x.toStringAsFixed(2)}'` string interpolation this
/// replaced, which had no grouping at all. Malaysia uses the same digit
/// grouping/decimal conventions in both English and Bahasa Malaysia, so
/// this is locale-independent — only the surrounding UI text changes
/// per-locale, not the number format itself.
final _myrFormat = NumberFormat.currency(
  locale: 'en',
  symbol: 'RM ',
  decimalDigits: 2,
);

String formatMyr(num amount) => _myrFormat.format(amount);
