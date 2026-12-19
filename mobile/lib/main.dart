import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/storage/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode && const bool.fromEnvironment('RESET_ONBOARDING')) {
    await AppPreferences.resetOnboarding();
  }
  runApp(const ProviderScope(child: DigitalKhata()));
}
