import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inventory/screens/low_stock_screen.dart';
import '../../products/models/product.dart';

import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/dashboard_data.dart';
import 'section_header.dart';

class RestockList extends ConsumerWidget {
  const RestockList(this.items, {super.key});
  final List<RestockItem> items;
  @override
  Widget build(BuildContext context, WidgetRef ref) => FlatRows([
    for (final item in items) _row(context, ref, item),
  ], 'Stock looks fine.');
  Widget _row(BuildContext context, WidgetRef ref, RestockItem item) {
    final empty = item.remaining == 0;
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          item.name,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: navy,
          ),
        ),
        Text(
          item.classification,
          style: const TextStyle(color: muted, fontSize: 12),
        ),
        Text(
          empty
              ? 'None left'
              : '${quantityText(item.remaining)} ${item.unit} left',
          style: TextStyle(color: empty ? lateRed : muted, fontSize: 12),
        ),
        const SizedBox(height: 1),
        SizedBox(
          width: 82,
          child: LinearProgressIndicator(
            minHeight: 3,
            borderRadius: BorderRadius.circular(3),
            value: empty ? 0 : item.remaining / (item.remaining + item.order),
            backgroundColor: empty ? lateRed : divider,
            color: lowAmber,
            semanticsLabel: '${item.remaining} ${item.unit} left',
          ),
        ),
      ],
    );
    final button = Semantics(
      label: item.name,
      child: OutlinedButton(
        onPressed: !item.hasSupplier
            ? () => choosePreferred(context, ref, item.productId)
            : item.order <= 0
            ? null
            : () => makeDrafts(context, ref, [item.productId]),
        style: OutlinedButton.styleFrom(
          foregroundColor: teal,
          side: const BorderSide(color: tealLight),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 36),
        ),
        child: Text(
          !item.hasSupplier
              ? 'Choose supplier'
              : item.order <= 0
              ? 'Covered'
              : 'Order ${quantityText(item.order)}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(14) > 19) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [detail, button],
      );
    }
    return Row(
      spacing: 10,
      children: [
        Expanded(child: detail),
        button,
      ],
    );
  }
}
