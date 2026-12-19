import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

class ShopkeeperShell extends StatelessWidget {
  const ShopkeeperShell(this.shell, {super.key});
  final StatefulNavigationShell shell;
  static const tabs = [
    ('Home', Icons.home_outlined, Icons.home_rounded),
    ('Sales', Icons.receipt_long_outlined, Icons.receipt_long),
    ('Stock', Icons.inventory_2_outlined, Icons.inventory_2),
    ('Udhaar', Icons.menu_book_outlined, Icons.menu_book),
    ('More', Icons.more_horiz, Icons.more_horiz),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: Material(
      color: white,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 1, color: divider),
            Row(children: [for (var i = 0; i < tabs.length; i++) _tab(i)]),
          ],
        ),
      ),
    ),
  );
  Widget _tab(int i) {
    final active = shell.currentIndex == i;
    final color = active ? navy : light;
    final (label, icon, selected) = tabs[i];
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: InkWell(
          onTap: () => shell.goBranch(i),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 9, 3, 5),
            child: Column(
              spacing: 3,
              children: [
                Icon(active ? selected : icon, color: color, size: 23),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
                Container(
                  width: 22,
                  height: 3,
                  decoration: BoxDecoration(
                    color: active ? teal : white,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
