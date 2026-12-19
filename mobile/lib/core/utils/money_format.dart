import 'package:intl/intl.dart';

final _rupees = NumberFormat.decimalPattern('en_IN');
String formatMoney(int paisa) {
  final amount = paisa.abs();
  final fraction = amount % 100;
  final decimal = fraction == 0
      ? ''
      : '.${fraction.toString().padLeft(2, '0')}';
  return '${paisa < 0 ? '-' : ''}Rs. ${_rupees.format(amount ~/ 100)}$decimal';
}

// Parse decimal digits directly so money never passes through a double.
int? rupeesToPaisa(String input) {
  final parts = RegExp(r'^(\d{1,8})(?:\.(\d{0,2}))?$').firstMatch(input.trim());
  if (parts == null) return null;
  return int.parse(parts[1]!) * 100 +
      int.parse((parts[2] ?? '').padRight(2, '0'));
}

String paisaToRupees(int value) =>
    '${value ~/ 100}.${(value % 100).toString().padLeft(2, "0")}';
