import 'package:material_ui/material_ui.dart';

import '../../auth/widgets/role_home.dart';
import '../../auth/models/user.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) => const RoleHome(Role.owner);
}
