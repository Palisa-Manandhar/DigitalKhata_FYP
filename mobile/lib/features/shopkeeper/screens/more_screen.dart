import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

import '../../auth/widgets/role_home.dart';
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
        ]) ...[
          ListTile(
            tileColor: white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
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
