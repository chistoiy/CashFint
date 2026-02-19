import 'package:intl/intl.dart';

class NumberUtils {
  static final NumberFormat _currencyFormat = NumberFormat('#,##0.00');
  static final NumberFormat _currencyFormatNoDecimal = NumberFormat('#,##0');
  static final NumberFormat _percentFormat = NumberFormat('0.0%');

  static String formatCurrency(double amount, {bool showDecimal = true}) {
    if (showDecimal) {
      return _currencyFormat.format(amount);
    }
    return _currencyFormatNoDecimal.format(amount);
  }

  static String formatCurrencyWithSymbol(
    double amount,
    String symbol, {
    bool showDecimal = true,
  }) {
    return '$symbol${formatCurrency(amount, showDecimal: showDecimal)}';
  }

  static String formatPercent(double value) {
    return _percentFormat.format(value);
  }

  static double parseAmount(String value) {
    final cleaned = value.replaceAll(',', '').replaceAll(' ', '');
    return double.tryParse(cleaned) ?? 0;
  }

  static bool isValidAmount(String value) {
    final cleaned = value.replaceAll(',', '').replaceAll(' ', '');
    final amount = double.tryParse(cleaned);
    if (amount == null) return false;
    return amount >= 0 && amount <= 999999.99;
  }

  static String formatCompact(double amount) {
    if (amount >= 10000) {
      return '${(amount / 10000).toStringAsFixed(1)}万';
    }
    return formatCurrency(amount, showDecimal: false);
  }
}
