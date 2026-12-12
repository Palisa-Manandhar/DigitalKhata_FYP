import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import 'app_preview_card.dart';

class FollowupPreviewCard extends StatelessWidget {
  const FollowupPreviewCard({super.key, required this.width});
  final double width;
  Widget customer(
    String initials,
    String name,
    String status,
    Color bg,
    Color fg, {
    bool due = false,
    bool message = false,
  }) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: white,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      spacing: 6,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: bg,
          child: Text(initials, style: TextStyle(color: fg, fontSize: 11)),
        ),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 12,
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        StatusChip(status, bg, fg),
        CircleAvatar(
          radius: 15,
          backgroundColor: due ? teal : fog,
          child: Icon(
            message ? Icons.chat_bubble_outline : Icons.notifications_none,
            size: 17,
            color: due ? white : slate,
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Example reminders',
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fog,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Row(
              spacing: 6,
              children: [
                CircleAvatar(radius: 4, backgroundColor: teal),
                Expanded(
                  child: Text(
                    'Udhaar Follow-up',
                    style: TextStyle(fontWeight: FontWeight.bold, color: navy),
                  ),
                ),
                Text('3 due', style: TextStyle(fontSize: 11)),
              ],
            ),
            customer(
              'RK',
              'Ramesh Kirana',
              'Due today',
              redChip,
              redText,
              due: true,
            ),
            customer('SD', 'Sita Dairy', 'In 2 days', blueChip, blueText),
            customer(
              'HB',
              'Himal Bakery',
              'Reminded',
              greenChip,
              greenText,
              message: true,
            ),
          ],
        ),
      ),
    ),
  );
}
