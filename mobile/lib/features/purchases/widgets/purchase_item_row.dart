import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../../../core/utils/money_format.dart';
import '../../products/models/product.dart';
import '../providers/purchase_draft_provider.dart';

class PurchaseItemRow extends StatefulWidget {
  const PurchaseItemRow(
    this.line,
    this.changed, {
    super.key,
    this.remove,
    this.receiving = false,
  });
  final DraftLine line;
  final VoidCallback changed;
  final VoidCallback? remove;
  final bool receiving;
  @override
  State<PurchaseItemRow> createState() => _ItemState();
}

class _ItemState extends State<PurchaseItemRow> {
  DraftLine get l => widget.line;
  late final qty = TextEditingController(text: l.quantity);
  @override
  void dispose() {
    qty.dispose();
    super.dispose();
  }

  void step(int n) {
    qty.text = quantityText(
      ((l.count ?? 0) + n).clamp(
        widget.receiving ? 0 : 1,
        widget.receiving ? l.ordered! * 2 : 999999999.999,
      ),
    );
    l.quantity = qty.text;
    widget.changed();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: white,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l.name} · ${units[l.unit]}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              Text(formatMoney(l.total)),
              if (widget.remove != null)
                IconButton(
                  tooltip: 'Remove item',
                  onPressed: widget.remove,
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          if (widget.receiving)
            Text(
              'Ordered ${quantityText(l.ordered!)} ${unitLabel(l.unit, l.ordered!)}',
            ),
          Row(
            children: [
              IconButton(
                onPressed: () => step(-1),
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: TextField(
                  controller: qty,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: fractional(l.unit),
                  ),
                  decoration: InputDecoration(
                    labelText: widget.receiving ? 'Received' : 'Quantity',
                  ),
                  onChanged: (v) {
                    l.quantity = v;
                    widget.changed();
                  },
                ),
              ),
              IconButton(onPressed: () => step(1), icon: const Icon(Icons.add)),
              Expanded(
                child: TextFormField(
                  initialValue: l.cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Cost (Rs.)'),
                  onChanged: (v) {
                    l.cost = v;
                    widget.changed();
                  },
                ),
              ),
            ],
          ),
          if (widget.receiving && (l.count ?? 0) > l.ordered!)
            const Text(
              'More than ordered. Please check the amount.',
              style: TextStyle(color: lowAmber),
            ),
        ],
      ),
    ),
  );
}
