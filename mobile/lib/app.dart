import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class DigitalKhata extends StatelessWidget {
  const DigitalKhata({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Digital Khata',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    routerConfig: appRouter,
  );
}
