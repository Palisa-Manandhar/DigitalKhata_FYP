import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../data/inventory_repository.dart';

import '../../../core/utils/money_format.dart';

class InventorySummary extends StatelessWidget {
  const InventorySummary(this.data, this.select, {super.key});
  final Inventory data;
  final ValueChanged<String> select;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final (key, label, color) in [
        (
          '',
          '${data.active} products · Stock worth ${formatMoney(data.value)} at cost',
          slate,
        ),
        ('LOW', ' · ${data.low} running low', lowAmber),
        ('OUT', ' · ${data.out} out', lateRed),
        (
          'ORDERED',
          ' · ${data.incoming} ${data.incoming == 1 ? 'delivery' : 'deliveries'} expected',
          tealDark,
        ),
      ])
        InkWell(
          onTap: () => select(key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
    ],
  );
}
