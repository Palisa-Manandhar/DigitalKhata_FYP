import 'package:nepali_utils/nepali_utils.dart';

String nepaliDate([DateTime? instant]) {
  final nepal = (instant ?? DateTime.now()).toUtc().add(
    const Duration(hours: 5, minutes: 45),
  );
  final day = DateTime(nepal.year, nepal.month, nepal.day);
  return NepaliDateFormat('EEE, d MMMM')
      .format(NepaliDateTime.fromDateTime(day));
}
