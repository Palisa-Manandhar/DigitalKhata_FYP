import '../../purchases/screens/new_purchase_screen.dart';

import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import 'package:go_router/go_router.dart';

class HomeActions extends StatelessWidget {
  const HomeActions({super.key});
  @override
  Widget build(BuildContext context) {
    Widget action(String title, IconData icon) => Expanded(
      child: OutlinedButton(
        onPressed: () {
          if (title == 'Stock in') {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(builder: (_) => const NewPurchaseScreen()),
            );
          } else {
            context.go('/shopkeeper/udhaar');
          }
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: white,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: divider),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            spacing: 7,
            children: [
              Icon(icon, size: 19, color: tealDark),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
    final radius = BorderRadius.circular(14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: buttonEdge, borderRadius: radius),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: FilledButton.icon(
              onPressed: () => context.push('/shop/checkout'),
              style: FilledButton.styleFrom(
                backgroundColor: teal,
                elevation: 0,
                minimumSize: const Size(0, 53),
                shape: RoundedRectangleBorder(borderRadius: radius),
              ),
              icon: const Icon(Icons.add, size: 24),
              label: const Text(
                'New sale',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
          ),
        ),
        Row(
          spacing: 12,
          children: [
            action('Payment', Icons.payments_outlined),
            action('Stock in', Icons.add_box_outlined),
          ],
        ),
      ],
    );
  }
}
