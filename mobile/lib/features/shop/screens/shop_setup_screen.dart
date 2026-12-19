import 'package:material_ui/material_ui.dart';

import '../widgets/shop_form.dart';

class ShopSetupScreen extends StatelessWidget {
  const ShopSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => const ShopForm(setup: true);
}
