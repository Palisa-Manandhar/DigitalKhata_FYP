import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';

import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_logo.dart';
import '../../../core/storage/app_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Count the full splash duration from the first rendered Flutter frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open();
    });
  }

  Future<void> _open() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final seen = await AppPreferences.seen;
    if (!mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    if (container.read(authProvider).status == AuthStatus.unknown) {
      await container.read(authProvider.notifier).restore();
    }
    // The router sends restored users directly to their own home.
    if (mounted) context.go(seen ? '/welcome' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: navy,
    body: Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(colors: [glow, navy]),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 600),
                    builder: (context, value, child) =>
                        Opacity(opacity: value, child: child),
                    child: const SingleChildScrollView(
                      child: Column(
                        children: [
                          AppLogo(dark: true),
                          SizedBox(height: 10),
                          Text(
                            "Your shop's khata, simple and safe",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: lightGrey, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Text(
                'Made for kirana shops in Nepal',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedGrey, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
