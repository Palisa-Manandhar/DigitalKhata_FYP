import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

class StockSummaryStrip extends StatelessWidget {
  const StockSummaryStrip(this.summary, this.filter, {super.key});
  final StockSummary summary;
  final ValueChanged<String> filter;
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        '${summary.total} ${summary.total == 1 ? "product" : "products"}',
        style: const TextStyle(color: slate, fontSize: 13),
      ),
      for (final (key, label, color) in [
        ('LOW', '${summary.low} running low', lowAmber),
        ('OUT', '${summary.out} out of stock', lateRed),
      ]) ...[
        const Text(' · '),
        InkWell(
          onTap: () => filter(key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
