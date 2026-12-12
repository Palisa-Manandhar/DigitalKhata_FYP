import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class AppPreviewCard extends StatelessWidget {
  const AppPreviewCard({super.key});
  Widget tile(String label, String total, bool due) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: due ? orangeTile : mintDeep,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: due ? orangeText : teal,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            total,
            style: TextStyle(
              fontSize: 16,
              color: due ? orangeText : navy,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
  Widget sale(
    String initials,
    String name,
    String item,
    String amount,
    bool paid,
  ) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      spacing: 8,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: paid ? mintDeep : orangeTile,
          child: Text(
            initials,
            style: const TextStyle(fontSize: 11, color: navy),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              Text(item, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 11,
            color: navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        StatusChip(
          paid ? 'Paid' : 'Udhaar',
          paid ? greenChip : orangeTile,
          paid ? greenText : orangeText,
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: navy.withValues(alpha: .09),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          spacing: 8,
          children: [
            tile("Today's Sales", 'NPR 18,450', false),
            tile('Udhaar Due', 'NPR 42,600', true),
          ],
        ),
        sale('SS', 'Sita Sharma', 'Basmati Rice', 'NPR 2,350', true),
        sale('MT', 'Maya Tamang', 'Cooking Oil 5L', 'NPR 4,200', false),
      ],
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, this.bg, this.fg, {super.key});
  final String label;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 10),
    ),
  );
}
