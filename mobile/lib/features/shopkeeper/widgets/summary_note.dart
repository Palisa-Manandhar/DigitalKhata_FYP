import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/utils/money_format.dart';

import '../models/dashboard_data.dart';
import 'today_sales_block.dart';

class SummaryNote extends StatelessWidget {
  const SummaryNote(this.data, {super.key});
  final DashboardData data;
  @override
  Widget build(BuildContext context) {
    TextSpan money(int value, {bool late = false}) => TextSpan(
      text: formatMoney(value).replaceAll(' ', '\u00a0'),
      style: figures.copyWith(color: late ? lateRed : navy),
    );
    return Container(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: paperEdge),
      ),
      foregroundDecoration: BoxDecoration(
        border: const Border(left: BorderSide(color: teal, width: 4)),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'People owe you '),
            money(data.owed),
            const TextSpan(text: ' in total. '),
            if (data.late > 0) ...[
              money(data.late, late: true),
              TextSpan(
                text:
                    ' of it is late, mostly from ${data.lateCustomers} ${data.lateCustomers == 1 ? 'customer' : 'customers'}. ',
              ),
            ],
            TextSpan(
              text: data.lowStock == 0
                  ? 'Stock looks fine.'
                  : '${data.lowStock} ${data.lowStock == 1 ? 'item is' : 'items are'} running low.',
            ),
          ],
        ),
        style: const TextStyle(fontSize: 14, height: 1.6, color: navy),
      ),
    );
  }
}
