import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/dashboard_data.dart';

import 'package:url_launcher/url_launcher.dart';

import 'initials_avatar.dart';
import 'section_header.dart';

class CollectList extends StatelessWidget {
  const CollectList(this.items, {super.key});
  final List<CollectItem> items;
  Future<void> _call(BuildContext context, CollectItem item) async {
    final phone = item.phone?.trim() ?? '';
    if (phone.isEmpty) {
      notifyShop(context, 'No phone number saved for ${item.name}');
      return;
    }
    try {
      if (await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      /* Some devices have no dialer. */
    }
    if (context.mounted) notifyShop(context, 'Could not open the phone dialer');
  }

  @override
  Widget build(BuildContext context) => FlatRows([
    for (final item in items)
      PersonRow(
        item.name,
        '${item.daysLate} days late${item.previouslyLate ? ', paid late before' : ''}',
        item.amount,
        color: item.daysLate >= 14 ? lateRed : lowAmber,
        action: IconButton.outlined(
          tooltip: 'Call ${item.name}',
          style: IconButton.styleFrom(
            foregroundColor: teal,
            side: const BorderSide(color: tealLight),
          ),
          onPressed: () => _call(context, item),
          icon: const Icon(Icons.call_outlined, size: 19),
        ),
      ),
  ], 'No one is late. Nice work.');
}
