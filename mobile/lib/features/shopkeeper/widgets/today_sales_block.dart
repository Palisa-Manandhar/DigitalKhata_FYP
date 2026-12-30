import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/utils/money_format.dart';

import '../models/dashboard_data.dart';

const figures = TextStyle(
  color: navy,
  fontWeight: FontWeight.bold,
  fontFeatures: [FontFeature.tabularFigures()],
);

class TodaySalesBlock extends StatelessWidget {
  const TodaySalesBlock(this.data, {super.key});
  final DashboardData data;
  @override
  Widget build(BuildContext context) {
    final diff = data.today - data.yesterday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        const Text('Sold today', style: TextStyle(fontSize: 14, color: muted)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: 'Rs. ',
              style: figures.copyWith(fontSize: 21, color: muted),
              children: [
                TextSpan(
                  text: formatMoney(data.today).replaceFirst('Rs. ', ''),
                  style: figures.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 40,
                    letterSpacing: -1.4,
                  ),
                ),
              ],
            ),
            maxLines: 1,
          ),
        ),
        Text.rich(
          TextSpan(
            text:
                '${data.bills} ${data.bills == 1 ? 'transaction' : 'transactions'} · ${data.customers} ${data.customers == 1 ? 'customer' : 'customers'}${data.today == 0 && data.yesterday == 0 ? '' : ' · '}',
            children: [
              if (data.today != 0 || data.yesterday != 0)
                TextSpan(
                  text: diff == 0
                      ? 'Same as yesterday'
                      : '${formatMoney(diff.abs()).replaceAll(' ', '\u00a0')} ${diff > 0 ? 'more' : 'less'} than yesterday',
                  style: TextStyle(
                    color: diff > 0 ? greenText : muted,
                    fontWeight: FontWeight.w600,
                    fontFeatures: figures.fontFeatures,
                  ),
                ),
            ],
          ),
          style: const TextStyle(fontSize: 13, height: 1.5, color: muted),
        ),
      ],
    );
  }
}
