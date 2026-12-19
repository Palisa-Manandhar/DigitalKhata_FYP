import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/utils/money_format.dart';

import 'today_sales_block.dart';

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) {
    const colors = [mintDeep, orangeTile, lavender, blueChip];
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 19,
        backgroundColor:
            colors[name.runes.fold<int>(0, (sum, c) => sum + c) %
                colors.length],
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            child: Text(
              initials,
              style: const TextStyle(
                color: navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PersonRow extends StatelessWidget {
  const PersonRow(
    this.name,
    this.detail,
    this.amount, {
    this.action,
    this.color = muted,
    super.key,
  });
  final String name, detail;
  final int amount;
  final Color color;
  final Widget? action;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked =
          box.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(14) > 17;
      final price = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          formatMoney(amount),
          maxLines: 1,
          style: figures.copyWith(fontSize: 14),
        ),
      );
      return Row(
        spacing: 10,
        children: [
          InitialsAvatar(name),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: navy,
                  ),
                ),
                Text(
                  detail,
                  style: TextStyle(fontSize: 12, height: 1.4, color: color),
                ),
                if (stacked) price,
              ],
            ),
          ),
          if (!stacked)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .30),
              child: price,
            ),
          ?action,
        ],
      );
    },
  );
}
