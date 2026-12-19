import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/supplier.dart';

import 'package:url_launcher/url_launcher.dart';

class CallSupplier extends StatelessWidget {
  const CallSupplier(this.phone, {super.key});
  final String phone;
  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Call $phone',
    style: IconButton.styleFrom(
      backgroundColor: mintDeep,
      foregroundColor: tealDark,
    ),
    onPressed: () async {
      try {
        if (await launchUrl(
          Uri(scheme: 'tel', path: phone),
          mode: LaunchMode.externalApplication,
        )) {
          return;
        }
      } catch (_) {
        /* Show the number if there is no dialer. */
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cannot open dialer. Call $phone')),
        );
      }
    },
    icon: const Icon(Icons.call_outlined),
  );
}

class SupplierRow extends StatelessWidget {
  const SupplierRow(this.s, this.open, {super.key});
  final Supplier s;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Material(
    color: white,
    child: InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    s.name,
                    style: TextStyle(
                      color: s.active ? navy : muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${usual(s.days)} · ${s.count} ${s.count == 1 ? 'product' : 'products'}',
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                  if (!s.active)
                    const Text('Hidden', style: TextStyle(color: muted)),
                ],
              ),
            ),
            Flexible(
              flex: 2,
              child: Text(
                s.phone,
                style: TextStyle(color: s.active ? navy : muted, fontSize: 13),
              ),
            ),
            CallSupplier(s.phone),
          ],
        ),
      ),
    ),
  );
}
