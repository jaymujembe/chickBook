import 'package:intl/intl.dart';

final NumberFormat _numberFormat = NumberFormat('#,##0');
final DateFormat _dateFormat = DateFormat('d MMM yyyy');
final DateFormat _shortDateFormat = DateFormat('d MMM');

/// 5000 -> "5,000"
String formatNumber(num value) => _numberFormat.format(value);

/// 4500 -> "K4,500"
String formatMoney(num value) => 'ZMW${_numberFormat.format(value)}';

/// "12 Oct 2026"
String formatDate(DateTime date) => _dateFormat.format(date);

/// "12 Oct"
String formatShortDate(DateTime date) => _shortDateFormat.format(date);

/// 142.0 -> "142", 2.5 -> "2.5"
String formatBags(double bags) =>
    bags == bags.roundToDouble() ? formatNumber(bags) : bags.toStringAsFixed(1);

  final DateFormat _dayLabelFormat = DateFormat('EEEE, d MMM');

/// "SATURDAY, 17 OCT"
String formatDayLabel(DateTime date) =>
    _dayLabelFormat.format(date).toUpperCase();  