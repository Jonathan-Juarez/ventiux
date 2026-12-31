import 'package:intl/intl.dart';

// Formatea montos omitiendo .00 y conservando 2 decimales solo cuando existen centavos
class AppCurrency {
  static const NumberFormat formatter = SmartCurrencyFormat();
  static final _intFmt = NumberFormat.currency(locale: 'es_MX', symbol: '\$', decimalDigits: 0);
  static final _decFmt = NumberFormat.currency(locale: 'es_MX', symbol: '\$', decimalDigits: 2);

  static String format(num? value) {
    final v = (value ?? 0).toDouble();
    final rounded = (v * 100).roundToDouble() / 100;
    return (rounded % 1 == 0) ? _intFmt.format(rounded) : _decFmt.format(rounded);
  }

  static String formatInput(num? value) {
    if (value == null) return '';
    final rounded = (value * 100).roundToDouble() / 100;
    return (rounded % 1 == 0) ? rounded.toInt().toString() : rounded.toStringAsFixed(2);
  }
}

// Adapter compatible con NumberFormat para omitir .00 en toda la app y PDFs
class SmartCurrencyFormat implements NumberFormat {
  const SmartCurrencyFormat();

  @override
  String format(Object? number) =>
      AppCurrency.format(number is num ? number : (double.tryParse('$number') ?? 0.0));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
