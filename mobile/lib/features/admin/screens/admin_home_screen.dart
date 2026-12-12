import 'package:material_ui/material_ui.dart';

import '../../auth/widgets/role_home.dart';
import '../../auth/models/user.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});
  @override
  Widget build(BuildContext context) => const RoleHome(Role.admin);
}
