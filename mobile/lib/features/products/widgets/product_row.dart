import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

import '../../../core/utils/money_format.dart';
import 'stock_bar.dart';

class ProductRow extends StatelessWidget {
  const ProductRow(this.product, {super.key, this.onTap});
  final Product product;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = product;
    return Material(
      color: white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      p.name,
                      style: TextStyle(
                        color: p.active ? navy : muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${p.category ?? "Uncategorised"} · ${formatMoney(p.price)} / ${p.label}',
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                    if (!p.active)
                      const Text(
                        'Hidden from sales',
                        style: TextStyle(color: muted),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 7,
                  children: [
                    Text(
                      p.stock == 0 ? 'None left' : p.amount(p.stock),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: stockColor(p),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 80, child: StockBar(p)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
