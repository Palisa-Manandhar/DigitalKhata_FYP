import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../../../core/utils/nepali_date.dart';
import '../../auth/models/user.dart';
import 'section_header.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader(this.user, {super.key});
  final User user;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              user.shopName ?? 'My shop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                color: navy,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Namaste, ${user.fullName.trim().split(RegExp(r'\s+')).first} ji · ${nepaliDate()}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: muted),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: 'Notifications',
        onPressed: () => notifyShop(context, 'Notifications coming soon'),
        icon: const Stack(
          children: [
            Icon(Icons.notifications_none_rounded, color: navy, size: 27),
            Positioned(
              top: 1,
              right: 3,
              child: CircleAvatar(radius: 4, backgroundColor: lateRed),
            ),
          ],
        ),
      ),
    ],
  );
}
