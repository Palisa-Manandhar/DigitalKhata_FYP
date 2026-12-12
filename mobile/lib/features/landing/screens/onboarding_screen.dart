import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/page_dots.dart';
import '../../../core/storage/app_preferences.dart';
import '../models/onboarding_item.dart';
import '../widgets/onboarding_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int index = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void move(int page) => controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 330),
    curve: Curves.easeOutCubic,
  );
  Future<void> finish() async {
    await AppPreferences.complete();
    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final last = index == slides.length - 1;
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && index > 0) move(index - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 14, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AppLogo(iconOnly: true),
                        TextButton(
                          onPressed: finish,
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              color: teal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: controller,
                      onPageChanged: (i) => setState(() => index = i),
                      children: [
                        for (final slide in slides) OnboardingPage(slide),
                      ],
                    ),
                  ),
                  PageDots(index, slides.length),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: AppButton(
                      last ? 'Get started' : 'Next',
                      last ? finish : () => move(index + 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
