import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

void notifyShop(BuildContext context, [String message = 'Coming soon']) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, this.link, {this.count, super.key});
  final String title, link;
  final int? count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 14, 4),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  if (count != null)
                    TextSpan(
                      text: ' · $count',
                      style: const TextStyle(
                        color: muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              style: const TextStyle(
                color: navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => link == 'Stock'
              ? context.go('/shopkeeper/stock')
              : link == 'All sales'
              ? context.go('/shopkeeper/sales')
              : link == 'All udhaar'
              ? context.go('/shopkeeper/udhaar')
              : link == 'Reports'
              ? context.push('/shop/performance')
              : notifyShop(context),
          style: TextButton.styleFrom(
            foregroundColor: teal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: Text(
            link,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class FlatRows extends StatelessWidget {
  const FlatRows(this.children, this.empty, {super.key});
  final List<Widget> children;
  final String empty;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: white,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(empty),
            ),
          for (final (i, row) in children.indexed) ...[
            if (i > 0) const Divider(height: 1, color: divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: row,
            ),
          ],
        ],
      ),
    ),
  );
}
