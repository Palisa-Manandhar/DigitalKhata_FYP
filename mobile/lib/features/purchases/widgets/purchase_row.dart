import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/purchase.dart';

import '../../../core/utils/money_format.dart';

class PurchaseRow extends StatelessWidget {
  const PurchaseRow(this.purchase, this.open, {super.key});
  final Purchase purchase;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final p = purchase;
    final color = switch (p.status) {
      'RECEIVED' => greenText,
      'ORDERED' => tealDark,
      _ => muted,
    };
    return Material(
      color: white,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 5,
                  children: [
                    Text(
                      p.supplier,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: navy,
                        decoration: p.status == 'CANCELLED'
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    Text(
                      '${p.number} · ${p.items.length} ${p.items.length == 1 ? 'item' : 'items'} · ${p.ordered == null ? 'created' : 'ordered'} ${shortDate(p.ordered ?? p.created)}',
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 5,
                  children: [
                    Text(
                      formatMoney(p.total),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    Text(
                      p.label,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        decoration: p.status == 'CANCELLED'
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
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
