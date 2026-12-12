import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/onboarding_item.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage(this.item, {super.key});
  final OnboardingItem item;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: item.visual),
          const SizedBox(height: 32),
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.5, color: slate),
          ),
        ],
      ),
    ),
  );
}
