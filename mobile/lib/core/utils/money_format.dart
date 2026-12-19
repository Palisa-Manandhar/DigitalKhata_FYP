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
