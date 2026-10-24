import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _numberFormat = NumberFormat('#,##0');
final NumberFormat _moneyFormat = NumberFormat('#,##0.00');
final DateFormat _dateFormat = DateFormat('d MMM yyyy');
final DateFormat _shortDateFormat = DateFormat('d MMM');
final DateFormat _dayLabelFormat = DateFormat('EEEE, d MMM');

/// 5000 -> "5,000"
String formatNumber(num value) => _numberFormat.format(value);

/// 4500 -> "ZMW 4,500"   18.5 -> "ZMW 18.50"
String formatMoney(num value) {
  final hasCents = (value * 100).round() % 100 != 0;
  final number =
      hasCents ? _moneyFormat.format(value) : _numberFormat.format(value);
  return 'ZMW $number';
}

/// "12 Oct 2026"
String formatDate(DateTime date) => _dateFormat.format(date);

/// "12 Oct"
String formatShortDate(DateTime date) => _shortDateFormat.format(date);

/// 142.0 -> "142", 2.5 -> "2.5"
String formatBags(double bags) =>
    bags == bags.roundToDouble() ? formatNumber(bags) : bags.toStringAsFixed(1);

/// "SATURDAY, 17 OCT"
String formatDayLabel(DateTime date) =>
    _dayLabelFormat.format(date).toUpperCase();

/// Reads "18.5" or "18,5" as 18.5. Returns null if it is not a number.
double? parseDecimal(String text) {
  return double.tryParse(text.trim().replaceAll(',', '.'));
}

/// For money and bag fields: digits, one dot or comma, up to 2 decimals.
final List<TextInputFormatter> decimalInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
];

/// 1.85 -> "1.85 kg"
String formatKg(double kg) => '${kg.toStringAsFixed(2)} kg';

/// 1850 -> "1,850 g"
String formatGrams(double grams) => '${formatNumber(grams)} g';

/// 1.85 (kg) -> "1,850 g". Weights are saved in kg but shown in grams.
String formatWeight(double kg) => formatGrams(kg * 1000);