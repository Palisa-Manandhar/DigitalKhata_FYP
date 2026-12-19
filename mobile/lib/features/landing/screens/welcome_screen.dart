import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_logo.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/widgets/app_button.dart';
import '../widgets/illustrations/shopkeeper_illustration.dart';
import '../widgets/app_preview_card.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppLogo(),
                      const SizedBox(height: 22),
                      const Text(
                        'Namaste!',
                        style: TextStyle(
                          color: teal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        "Your shop's khata, simple and safe.",
                        style: TextStyle(
                          fontSize: 25,
                          height: 1.2,
                          color: navy,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sales, udhaar and stock in one place. Made for small shops across Nepal.',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: slate,
                        ),
                      ),
                      const Spacer(),
                      const Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 350,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                ShopkeeperIllustration(width: 238),
                                Padding(
                                  padding: EdgeInsets.only(top: 150),
                                  child: MediaQueryPreview(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      AppButton(
                        'Create account',
                        () => context.push('/register'),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        'Log in',
                        () => context.push('/login'),
                        outlined: true,
                      ),
                      const SizedBox(height: 14),
                      const Center(
                        child: Text(
                          'For shop owners and their customers',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: mutedGrey),
                        ),
                      ),
                      if (kDebugMode)
                        Center(
                          child: TextButton(
                            onPressed: () async {
                              await AppPreferences.resetOnboarding();
                              if (context.mounted) context.go('/onboarding');
                            },
                            child: const Text(
                              'Show intro again',
                              style: TextStyle(fontSize: 12, color: tealDark),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class MediaQueryPreview extends StatelessWidget {
  const MediaQueryPreview({super.key});
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.15,
    child: const AppPreviewCard(),
  );
}
