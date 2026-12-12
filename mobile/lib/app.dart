import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class DigitalKhata extends ConsumerWidget {
  const DigitalKhata({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Digital Khata',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    routerConfig: ref.watch(routerProvider),
  );
}
