import 'package:material_ui/material_ui.dart';

import '../widgets/illustrations/record_illustration.dart';
import '../widgets/illustrations/stock_illustration.dart';
import '../widgets/followup_preview_card.dart';

class OnboardingItem {
  const OnboardingItem(this.title, this.description, this.visual);
  final String title, description;
  final Widget visual;
}

const slides = [
  OnboardingItem(
    'Record sales and udhaar',
    'Save cash, digital and credit sales in a few taps. No more lost paper notebooks.',
    RecordIllustration(width: 260),
  ),
  OnboardingItem(
    'Know your stock',
    'Stock updates automatically, with reorder advice based on what you actually sell.',
    StockIllustration(width: 260),
  ),
  OnboardingItem(
    'Collect udhaar on time',
    'See who to follow up with first, and send polite SMS reminders.',
    FollowupPreviewCard(width: 300),
  ),
];
