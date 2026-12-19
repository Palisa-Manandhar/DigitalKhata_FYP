import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

Color stockColor(Product p) => !p.active
    ? muted
    : p.status == 'OUT'
    ? lateRed
    : p.status == 'LOW'
    ? lowAmber
    : tealDark;

class StockBar extends StatelessWidget {
  const StockBar(this.product, {super.key});
  final Product product;
  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: product.stock == 0
        ? 0
        : product.level == 0
        ? 1
        : (product.stock / (product.level * 2)).clamp(0, 1),
    minHeight: 4,
    borderRadius: BorderRadius.circular(4),
    backgroundColor: divider,
    color: stockColor(product),
  );
}
