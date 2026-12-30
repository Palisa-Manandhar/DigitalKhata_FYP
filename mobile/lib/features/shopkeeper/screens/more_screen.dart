import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

import '../../auth/widgets/role_home.dart';
import '../../customers/screens/customers_screen.dart';
import '../../auth/models/user.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) => RoleHome(
    Role.owner,
    menu: Column(
      children: [
        for (final item in [
          ('Shop profile', Icons.storefront_outlined, '/shop/profile'),
          ('Suppliers', Icons.local_shipping_outlined, '/shop/suppliers'),
          ('Categories', Icons.category_outlined, '/shop/categories'),
          ('Customers', Icons.people_outline, CustomersScreen.path),
          ('Manage brands', Icons.sell_outlined, '/shop/brands'),
        ]) ...[
          ListTile(
            tileColor: white,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: MediaQuery.textScalerOf(context).scale(16) > 20 ? 0 : 8,
            ),
            leading: Icon(item.$2, color: tealDark),
            title: Text(
              item.$1,
              style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(Icons.chevron_right, color: muted),
            onTap: () => context.push(item.$3),
          ),
          const Divider(height: 1, color: divider),
        ],
      ],
    ),
  );
}
