import 'package:material_ui/material_ui.dart';

import '../models/dashboard_data.dart';
import 'initials_avatar.dart';
import 'section_header.dart';

class RecentSalesList extends StatelessWidget {
  const RecentSalesList(this.items, {super.key});
  final List<RecentSale> items;
  @override
  Widget build(BuildContext context) => FlatRows([
    for (final sale in items)
      PersonRow(sale.name, '${sale.time} · ${sale.payment}', sale.amount),
  ], 'No sales yet today.');
}
