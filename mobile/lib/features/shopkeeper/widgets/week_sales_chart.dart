import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/utils/money_format.dart';

import '../models/dashboard_data.dart';
import 'today_sales_block.dart';

class WeekSalesChart extends StatelessWidget {
  const WeekSalesChart(this.data, {super.key});
  final DashboardData data;
  @override
  Widget build(BuildContext context) {
    final days = data.week;
    if (days.isEmpty || data.weekTotal == 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text('No sales yet this week.'),
      );
    }
    final best = days.reduce((a, b) => a.amount >= b.amount ? a : b);
    final peak = days.indexOf(best);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 15),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, day) in days.indexed)
                Expanded(
                  child: _bar(
                    day,
                    day.amount / best.amount,
                    i == peak,
                    i == days.length - 1,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 15),
          LayoutBuilder(
            builder: (context, box) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < box.maxWidth ~/ 8; i++)
                  const SizedBox(
                    width: 4,
                    height: 1,
                    child: ColoredBox(color: lightGrey),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              const Text(
                'Total this week',
                style: TextStyle(fontSize: 14, color: muted),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMoney(data.weekTotal),
                  maxLines: 1,
                  style: figures.copyWith(fontSize: 17),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(
    DaySales day,
    double fraction,
    bool best,
    bool today,
  ) => Semantics(
    label: '${day.label}, ${formatMoney(day.amount)}${best ? ', Best' : ''}',
    excludeSemantics: true,
    child: Column(
      key: ValueKey('day-${day.label}'),
      children: [
        if (best)
          const Padding(
            padding: EdgeInsets.only(bottom: 5),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Best',
                style: TextStyle(
                  color: tealDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        Container(
          height: 95 * fraction,
          width: 21,
          decoration: BoxDecoration(
            color: today
                ? teal
                : best
                ? tealLight
                : barPale,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            day.label,
            style: TextStyle(
              color: today ? navy : muted,
              fontWeight: today ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ],
    ),
  );
}
